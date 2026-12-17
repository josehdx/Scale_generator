// [atomic:ui_honesty_stage4_of_5]
// [atomic:ui_honesty_stage3_of_5]
// [atomic:policy_exclusions_stage2]
// [atomic:trainer_gp_viewer_stage2_material_fix]
// [atomic:trainer_gp_viewer_stage2]
// [atomic:patch_stage_b]
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/gp_beat.dart';
import '../models/gp_score.dart';
import '../models/gp_track.dart';
import '../services/gpx_parser_service.dart';
import '../services/midi_service.dart';
import '../services/playback_scheduler.dart';
import '../services/recent_files_service.dart';
import '../utils/gp_timeline.dart';
import '../widgets/gpx_viewer/gpx_recent_files_view.dart';
import '../widgets/gpx_viewer/gpx_seek_bar.dart';
import '../widgets/gpx_viewer/gpx_track_menu.dart';
import '../utils/note_trainer_helper.dart';
import '../utils/studio_control_rules.dart';
import '../widgets/interactive_tab_display.dart';
import '../widgets/playback_control_bar.dart';
import '../widgets/studio/note_trainer_section.dart';
import '../widgets/studio/studio_components.dart';
import '../models/param_ranges.dart';

class GpxTabScreen extends StatefulWidget {
  /// Optional shortcut back to Main Studio with its Note-by-Note Trainer open.
  final VoidCallback? onSwitchToStudioTrainer;

  /// Incremented by the parent screen to auto-expand Note-by-Note Trainer here.
  final ValueListenable<int>? openTrainerSignal;

  /// Optional preloaded score (used by widget tests).
  final GpScore? initialScore;

  /// Optional initial muted track indices (used by widget tests).
  final Set<int> initialMutedTracks;

  const GpxTabScreen({
    super.key,
    this.onSwitchToStudioTrainer,
    this.openTrainerSignal,
    this.initialScore,
    this.initialMutedTracks = const <int>{},
  });

  @override
  State<GpxTabScreen> createState() => _GpxTabScreenState();
}

class _GpxTabScreenState extends State<GpxTabScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  GpScore? _score;
  bool _isLoading = false;
  List<Map<String, String>> _recentFiles = [];

  int _selectedTrackIndex = 0;

  /// Empty solo set = everything audible (minus muted tracks).
  Set<int> _soloedTracks = {};
  Set<int> _mutedTracks = {};

  /// Silence appended after the played range / song (in 16th notes). It used to
  /// insert fake rest beats into the track, which shifted every beat index and
  /// bar line after the insertion point; it is now pure scheduling.
  int _endRests = 0;
  double _speedMultiplier = 1.0;

  // The beat list is the track's own list: its identity is stable, so taps no
  // longer rebuild the tab view and reset its scroll position.
  List<GpBeat> get _parsedBeats {
    final GpScore? s = _score;
    if (s == null || s.tracks.isEmpty) return const [];
    return s.tracks[_selectedTrackIndex].beats;
  }

  final MidiService _midiService = MidiService();
  late final PlaybackScheduler _scheduler = PlaybackScheduler(MidiServiceSink(_midiService));
  bool _isMidiReady = false;
  bool _isPlaying = false;
  bool _isPaused = false;
  LoopMode _loopMode = LoopMode.off;
  final ValueNotifier<int> _playingIndexNotifier = ValueNotifier<int>(-1);

  /// Schedules are independent of speed, so they are cached per request.
  final Map<String, GpPlaybackPlan> _planCache = {};

  int _selectionStart = -1;
  int _selectionEnd = -1;
  int? _tapAnchorIndex;

  int _measuresPerLine = 3;
  double _fullTotalMs = 0.0;
  bool _isTrainerExpanded = false;
  bool _isTrainerEnabled = false;
  int _trainerNoteCount = 1;

  NoteTrainerRange get _trainerRange => NoteTrainerHelper.fromGpBeats(
        _parsedBeats,
        selectionStart: _selectionStart,
        selectionEnd: _selectionEnd,
      );

  int _trainerBarStep(GpTrack track, NoteTrainerRange range) {
    if (track.measureEndIndices.isEmpty || range.isEmpty) return 4;
    final int bar = track.barOfBeat(range.firstPlayableIndex);
    final int barStart = track.barStartIndex(bar);
    final int barEnd = track.measureEndIndices[bar].clamp(barStart, track.beats.length - 1);
    int count = 0;
    for (int i = barStart; i <= barEnd; i++) {
      if (!track.beats[i].isRest) count++;
    }
    return count > 1 ? count : 4;
  }

  void _onExternalTrainerSignal() {
    if (!mounted) return;
    setState(() => _isTrainerExpanded = true);
  }

  void _handleExternalMidiStop() {
    if (_isPlaying || _isPaused || _scheduler.isRunning) {
      _stopPlayback(resetPosition: false);
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialScore != null) {
      _score = widget.initialScore;
      _fullTotalMs = BarGrid(widget.initialScore!.masterBars, widget.initialScore!.playOrder).totalMs;
      _selectedTrackIndex = _firstPitchedTrack(widget.initialScore!);
      _mutedTracks = Set<int>.of(widget.initialMutedTracks);
    }
    widget.openTrainerSignal?.addListener(_onExternalTrainerSignal);
    _midiService.registerStopListener(_handleExternalMidiStop);
    _scheduler.isAudible = _isTrackAudible;
    _scheduler.onBeat = (int beat) {
      if (mounted) _playingIndexNotifier.value = beat;
    };
    _scheduler.onFinished = _onPlaybackFinished;
    _initMidi();
    _loadRecentFiles();
  }

  @override
  void didUpdateWidget(covariant GpxTabScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.openTrainerSignal != oldWidget.openTrainerSignal) {
      oldWidget.openTrainerSignal?.removeListener(_onExternalTrainerSignal);
      widget.openTrainerSignal?.addListener(_onExternalTrainerSignal);
    }
  }

  @override
  void dispose() {
    widget.openTrainerSignal?.removeListener(_onExternalTrainerSignal);
    _midiService.unregisterStopListener(_handleExternalMidiStop);
    _scheduler.dispose();
    _playingIndexNotifier.dispose();
    super.dispose();
  }

  bool _isTrackAudible(int trackIndex) =>
      _soloedTracks.isNotEmpty ? _soloedTracks.contains(trackIndex) : !_mutedTracks.contains(trackIndex);

  bool get _isSelectedTrackAudible =>
      _score != null &&
      _score!.tracks.isNotEmpty &&
      _isTrackAudible(_selectedTrackIndex);

  bool get _areAllTracksSilent =>
      _score != null &&
      _score!.tracks.isNotEmpty &&
      List<int>.generate(_score!.tracks.length, (i) => i).every((i) => !_isTrackAudible(i));

  void _unmuteCurrentOrAllTracks() {
    if (_score == null || _score!.tracks.isEmpty) return;
    setState(() {
      if (_areAllTracksSilent) {
        _mutedTracks.clear();
        _soloedTracks.clear();
      } else {
        _mutedTracks.remove(_selectedTrackIndex);
        if (_soloedTracks.isNotEmpty) {
          _soloedTracks.add(_selectedTrackIndex);
        }
      }
    });
    _scheduler.refreshAudibility();
  }

  void _clearRests() {
    if (_endRests == 0) return;
    setState(() => _endRests = 0);
  }

  Future<void> _initMidi() async {
    await _midiService.init();
    if (mounted) setState(() => _isMidiReady = _midiService.isReady);
  }

  void _showMessage(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text),
      backgroundColor: error ? Colors.redAccent : null,
    ));
  }

  // ---------------------------------------------------------------------------
  // Files
  // ---------------------------------------------------------------------------

  Future<void> _loadRecentFiles() async {
    final files = await RecentFilesService.load();
    if (mounted) setState(() => _recentFiles = files);
  }

  Future<void> _openRecentFile(String name, String storedPath) async {
    // Resolve against the current documents folder: stored absolute paths go
    // stale when iOS changes the app container.
    final String? path = await RecentFilesService.resolve(name, storedPath);
    if (path == null) {
      _showMessage('"$name" was not found. It may have been deleted.', error: true);
      final files = await RecentFilesService.remove(_recentFiles, storedPath);
      if (mounted) setState(() => _recentFiles = files);
      return;
    }
    await _processFile(() => GpxParserService.parseGpFile(name, path, null), saveRecent: true);
  }

  Future<void> _pickAndParseGp() async {
    await _processFile(() => GpxParserService.pickAndParse(), saveRecent: true);
  }

  /// The currently open song is only replaced once the new file parsed
  /// successfully; a failed or cancelled load leaves everything as it was.
  Future<void> _processFile(Future<GpScore?> Function() parseAction, {bool saveRecent = false}) async {
    setState(() => _isLoading = true);
    try {
      final GpScore? result = await parseAction();
      if (result == null) return; // picker cancelled
      if (saveRecent) {
        _recentFiles = await RecentFilesService.add(_recentFiles, result.fileName, result.filePath);
      }
      _scheduler.stop();
      _planCache.clear();
      if (!mounted) return;
      setState(() {
        _score = result;
        _fullTotalMs = BarGrid(result.masterBars, result.playOrder).totalMs;
        _selectedTrackIndex = _firstPitchedTrack(result);
        _soloedTracks = {};
        _mutedTracks = {};
        _selectionStart = -1;
        _selectionEnd = -1;
        _tapAnchorIndex = null;
        _trainerNoteCount = 1;
        _isPlaying = false;
        _isPaused = false;
      });
      _playingIndexNotifier.value = -1;
    } catch (e) {
      _showMessage(e is GpParseException ? e.message : 'Could not open the file.', error: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int _firstPitchedTrack(GpScore score) {
    for (int i = 0; i < score.tracks.length; i++) {
      if (!score.tracks[i].isPercussion) return i;
    }
    return 0;
  }

  void _closeFile() {
    _stopPlayback(resetPosition: true);
    _planCache.clear();
    setState(() {
      _score = null;
      _selectionStart = -1;
      _selectionEnd = -1;
      _tapAnchorIndex = null;
      _isTrainerEnabled = false;
      _trainerNoteCount = 1;
    });
  }

  // ---------------------------------------------------------------------------
  // Playback
  // ---------------------------------------------------------------------------

  GpPlaybackPlan _planFor(GpScore score, {required int from, required int to}) {
    final String key = '$_selectedTrackIndex|$from|$to|$_endRests';
    return _planCache.putIfAbsent(
      key,
      () => GpPlaybackPlanner.plan(
        score: score,
        mainTrack: _selectedTrackIndex,
        fromBeat: from,
        toBeat: to,
        tailRestSixteenths: _endRests,
      ),
    );
  }

  Future<void> _startPlayback() async {
    final GpScore? score = _score;
    if (score == null || !_isMidiReady || _parsedBeats.isEmpty) return;

    _midiService.stopAllPlayback(except: _handleExternalMidiStop);

    // Resume exactly where pause stopped (the scheduler remembers the position).
    if (_isPaused) {
      setState(() {
        _isPlaying = true;
        _isPaused = false;
      });
      await _scheduler.resume();
      return;
    }

    final bool hasSelection = _selectionStart != -1 && _selectionEnd != -1;
    final int selMin = hasSelection ? min(_selectionStart, _selectionEnd) : -1;
    final int selMax = hasSelection ? max(_selectionStart, _selectionEnd) : -1;

    int from = -1;
    int to = -1;
    if (_isTrainerEnabled) {
      final NoteTrainerRange range = _trainerRange;
      final int trainedEnd = range.endIndexForCount(_trainerNoteCount);
      if (trainedEnd >= 0) {
        from = range.isSelectionScoped ? range.startIndex : range.firstPlayableIndex;
        to = trainedEnd;
      }
    }
    if (from == -1 && to == -1) {
      if (hasSelection && (selMin != selMax || _loopMode == LoopMode.selection)) {
        from = selMin; // range (or a single beat looped on its own)
        to = selMax;
      } else if (hasSelection) {
        from = selMin; // single beat: play from there to the end
      }
    }

    final GpPlaybackPlan plan = _planFor(score, from: from, to: to);
    if (plan.events.isEmpty && plan.durationMs <= 0) return;

    setState(() {
      _isPlaying = true;
      _isPaused = false;
    });
    _playingIndexNotifier.value = plan.startBeat;
    _scheduler.speed = _speedMultiplier;
    await _scheduler.start(
      events: plan.events,
      durationMs: plan.durationMs,
      loop: _loopMode != LoopMode.off,
    );
  }

  void _onPlaybackFinished() {
    if (!mounted) return;
    setState(() {
      _isPlaying = false;
      _isPaused = false;
    });
    _playingIndexNotifier.value = -1;
  }

  void _pausePlayback() {
    _scheduler.pause();
    setState(() {
      _isPlaying = false;
      _isPaused = true;
    });
  }

  void _stopPlayback({bool resetPosition = false}) {
    _scheduler.stop();
    if (!mounted) return;
    setState(() {
      _isPlaying = false;
      _isPaused = false;
    });
    if (resetPosition) {
      _playingIndexNotifier.value = _selectionStart != -1 ? _selectionStart : -1;
    }
  }

  void _rewind() {
    final bool wasPlaying = _isPlaying;
    _stopPlayback(resetPosition: false);
    _playingIndexNotifier.value = 0;
    if (wasPlaying) _startPlayback();
  }

  void _onBeatTapped(int index) {
    final bool wasPlaying = _isPlaying;
    if (!_isPlaying) _scheduler.stop(); // a paused position belongs to the old selection
    setState(() {
      _isPaused = false;
      if (_tapAnchorIndex == null) {
        _tapAnchorIndex = index;
        _selectionStart = index;
        _selectionEnd = index;
      } else if (_tapAnchorIndex == index) {
        _tapAnchorIndex = null;
        _selectionStart = -1;
        _selectionEnd = -1;
      } else {
        _selectionStart = min(_tapAnchorIndex!, index);
        _selectionEnd = max(_tapAnchorIndex!, index);
        _tapAnchorIndex = null;
      }
      if (_selectionStart == -1 && _loopMode == LoopMode.selection) {
        _loopMode = LoopMode.all;
      }
      if (_isTrainerEnabled) {
        final NoteTrainerRange nextRange = _trainerRange;
        if (nextRange.totalPlayable < 2) {
          _isTrainerEnabled = false;
        } else {
          _trainerNoteCount = nextRange.clampCount(_trainerNoteCount);
        }
      }
    });
    if (wasPlaying && _isTrainerEnabled) {
      _stopPlayback(resetPosition: false);
      _startPlayback();
    }
  }

  void _clearSelection() {
    final bool wasPlaying = _isPlaying;
    if (!_isPlaying) _scheduler.stop();
    setState(() {
      _isPaused = false;
      _selectionStart = -1;
      _selectionEnd = -1;
      _tapAnchorIndex = null;
      if (_loopMode == LoopMode.selection) {
        _loopMode = LoopMode.all;
      }
      if (_isTrainerEnabled) {
        final NoteTrainerRange nextRange = _trainerRange;
        if (nextRange.totalPlayable < 2) {
          _isTrainerEnabled = false;
        } else {
          _trainerNoteCount = nextRange.clampCount(_trainerNoteCount);
        }
      }
    });
    if (wasPlaying && _isTrainerEnabled) {
      _stopPlayback(resetPosition: false);
      _startPlayback();
    } else if (!_isPlaying && _parsedBeats.isNotEmpty) {
      _playingIndexNotifier.value = 0;
    }
  }

  bool get _canUseSelectionLoop =>
      !_isTrainerEnabled && _selectionStart != -1 && _selectionEnd != -1;

  void _cycleLoopMode() {
    setState(() {
      if (_loopMode == LoopMode.off) {
        _loopMode = LoopMode.all;
      } else if (_loopMode == LoopMode.all && _canUseSelectionLoop) {
        _loopMode = LoopMode.selection;
      } else {
        _loopMode = LoopMode.off;
      }
    });
    _scheduler.loop = _loopMode != LoopMode.off;
  }

  void _onSpeedChanged(double s) {
    final double v = s.clamp(0.1, 2.0).toDouble();
    setState(() => _speedMultiplier = v);
    _scheduler.speed = v; // takes effect immediately, no restart needed
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final beats = _parsedBeats;
    final bool hasFile = _score != null;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _pickAndParseGp,
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Open .gp File'),
                ),
                if (_isLoading) const Padding(padding: EdgeInsets.only(top: 6), child: LinearProgressIndicator()),
                if (hasFile) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_score!.songTitleFormatted, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.blueAccent), overflow: TextOverflow.ellipsis),
                            Text(_score!.fileName, style: const TextStyle(fontSize: 11, color: Colors.grey), overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      if (_score!.tracks.isNotEmpty)
                        IconButton(
                          key: const Key('gp_tracks_menu_button'),
                          tooltip: _areAllTracksSilent
                              ? 'Tracks (all tracks muted)'
                              : (!_isSelectedTrackAudible
                                  ? 'Tracks (viewed track muted)'
                                  : 'Tracks'),
                          icon: Icon(
                            _areAllTracksSilent
                                ? Icons.volume_off
                                : (!_isSelectedTrackAudible ? Icons.volume_mute : Icons.tune),
                            color: _areAllTracksSilent
                                ? Colors.redAccent
                                : (!_isSelectedTrackAudible ? Colors.orangeAccent : Colors.amberAccent),
                          ),
                          onPressed: _openTrackMenu,
                        ),
                      IconButton(tooltip: 'Close file', icon: const Icon(Icons.close, color: Colors.redAccent), onPressed: _closeFile),
                    ],
                  ),
                  if (_areAllTracksSilent || !_isSelectedTrackAudible)
                    Container(
                      key: const Key('gp_muted_track_banner'),
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (_areAllTracksSilent ? Colors.red : Colors.orange).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: (_areAllTracksSilent ? Colors.redAccent : Colors.orangeAccent).withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _areAllTracksSilent ? Icons.volume_off : Icons.volume_mute,
                            size: 16,
                            color: _areAllTracksSilent ? Colors.redAccent : Colors.orangeAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _areAllTracksSilent
                                  ? 'All tracks are muted — playback is silent.'
                                  : 'Viewed track "${_score!.tracks[_selectedTrackIndex].name}" is muted.',
                              style: const TextStyle(fontSize: 11, color: Colors.white70),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          TextButton(
                            key: const Key('gp_unmute_tracks_button'),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: const Size(48, 28),
                            ),
                            onPressed: _unmuteCurrentOrAllTracks,
                            child: const Text('Unmute', style: TextStyle(fontSize: 11)),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (!hasFile && _isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (!hasFile)
            Expanded(
              child: Column(
                children: [
                  if (_isTrainerExpanded)
                    Container(
                      margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade900.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Note-by-Note Trainer ready — open a .gp file below to start training.',
                              style: TextStyle(fontSize: 12, color: Colors.white70),
                            ),
                          ),
                          if (widget.onSwitchToStudioTrainer != null)
                            TextButton(
                              key: const Key('gp_empty_back_to_studio_trainer'),
                              onPressed: widget.onSwitchToStudioTrainer,
                              child: const Text('Main Studio'),
                            ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: GpxRecentFilesView(
                      recentFiles: _recentFiles,
                      onOpen: _openRecentFile,
                      onRemove: (path) async {
                        final files = await RecentFilesService.remove(_recentFiles, path);
                        if (mounted) setState(() => _recentFiles = files);
                      },
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Expanded(
              child: beats.isEmpty
                  ? const Center(child: Text('No notes found.', style: TextStyle(color: Colors.grey, fontSize: 13)))
                  : _buildTabPanel(beats),
            ),
            Builder(
              builder: (_) {
                final NoteTrainerRange range = _trainerRange;
                final int totalPlayable = range.totalPlayable;
                final int clampedCount = range.clampCount(_trainerNoteCount);
                final bool hasSel = _selectionStart != -1 && _selectionEnd != -1;
                final int selMin = hasSel ? min(_selectionStart, _selectionEnd) : -1;
                final int selMax = hasSel ? max(_selectionStart, _selectionEnd) : -1;
                final String? scopeLabel = !hasSel
                    ? null
                    : (selMin == selMax
                        ? 'From Beat ${selMin + 1}'
                        : 'Selected group (Beats ${selMin + 1}–${selMax + 1})');
                final GpTrack track = _score!.tracks[_selectedTrackIndex];
                final int barStep = _trainerBarStep(track, range);

                return Material(
                  color: const Color(0xFF1A1A1A),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                      CollapsibleSection(
                        title: (_isTrainerEnabled && totalPlayable > 0)
                            ? '  Note-by-Note Trainer ($clampedCount/$totalPlayable)'
                            : '  Note-by-Note Trainer',
                        isExpanded: _isTrainerExpanded,
                        onToggle: () => setState(() => _isTrainerExpanded = !_isTrainerExpanded),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 220),
                          child: SingleChildScrollView(
                            child: NoteTrainerSection(
                              isEnabled: _isTrainerEnabled,
                              noteCount: clampedCount,
                              totalNotes: totalPlayable,
                              lickLength: barStep,
                              unitLabel: 'beats',
                              scopeLabel: scopeLabel,
                              fullButtonLabel: hasSel
                                  ? (selMin == selMax ? 'To End ($totalPlayable)' : 'Full Group ($totalPlayable)')
                                  : 'Full Track ($totalPlayable)',
                              quickSwitchLabel: widget.onSwitchToStudioTrainer != null
                                  ? 'Main Studio Trainer'
                                  : null,
                              onQuickSwitch: widget.onSwitchToStudioTrainer,
                              onToggleEnabled: (enabled) {
                                final bool wasPlaying = _isPlaying;
                                if (_isPaused) _scheduler.stop();
                                setState(() {
                                  _isTrainerEnabled = enabled && range.totalPlayable >= 2;
                                  _isPaused = false;
                                  if (_isTrainerEnabled) {
                                    _trainerNoteCount = range.clampCount(_trainerNoteCount);
                                    if (_loopMode == LoopMode.selection) {
                                      _loopMode = LoopMode.all;
                                    }
                                  }
                                });
                                if (wasPlaying) {
                                  _stopPlayback(resetPosition: false);
                                  _startPlayback();
                                }
                              },
                              onNoteCountChanged: (count) {
                                if (count == _trainerNoteCount) return;
                                final bool wasPlaying = _isPlaying;
                                if (_isPaused) _scheduler.stop();
                                setState(() {
                                  _trainerNoteCount = count;
                                  _isPaused = false;
                                });
                                if (wasPlaying) {
                                  _stopPlayback(resetPosition: false);
                                  _startPlayback();
                                }
                              },
                              onSliderChanged: (count) {
                                if (count == _trainerNoteCount) return;
                                setState(() => _trainerNoteCount = count);
                              },
                              onSliderChangeEnd: (_) {
                                if (_isPlaying) {
                                  _stopPlayback(resetPosition: false);
                                  _startPlayback();
                                } else if (_isPaused) {
                                  _scheduler.stop();
                                  setState(() => _isPaused = false);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        key: const Key('gp_seek_bar_tap_guard'),
                        behavior: HitTestBehavior.opaque,
                        onTap: _isTrainerEnabled
                            ? () => _showMessage(StudioControlRules.gpSeekDisabledReason)
                            : null,
                        child: IgnorePointer(
                          key: const Key('gp_seek_bar_guard'),
                          ignoring: _isTrainerEnabled,
                          child: Opacity(
                            opacity: _isTrainerEnabled ? 0.4 : 1.0,
                            child: GpxSeekBar(
                              scheduler: _scheduler,
                              idleDurationMs: _fullTotalMs,
                              isPlaying: _isPlaying,
                              // Seeking while stopped behaves like a pause at that position.
                              onSeeked: () {
                                if (!_isPlaying && !_isPaused) setState(() => _isPaused = true);
                              },
                            ),
                          ),
                        ),
                      ),
                      PlaybackControlBar(
                        isPlaying: _isPlaying,
                        isMidiReady: _isMidiReady,
                        isLooping: _loopMode != LoopMode.off,
                        hasSequence: beats.isNotEmpty,
                        hasSelection: _selectionStart != -1 && _selectionEnd != -1,
                        selectionStart: _selectionStart,
                        selectionEnd: _selectionEnd,
                        onPlay: () => _isPlaying ? _pausePlayback() : _startPlayback(),
                        onStop: () => _stopPlayback(resetPosition: true),
                        onToggleLoop: _cycleLoopMode,
                        onSave: () {},
                        onCopy: () {},
                        onClearSelection: _clearSelection,
                        onClearRests: _clearRests,
                        hasRests: _endRests > 0,
                        isPaused: _isPaused,
                        gpLoopMode: _loopMode,
                        canLoopSelection: _canUseSelectionLoop,
                        onCycleLoopMode: _cycleLoopMode,
                        onRewind: _rewind,
                        speedMultiplier: _speedMultiplier,
                        onSpeedChanged: _onSpeedChanged,
                        endRests: _endRests,
                        onEndRestsChanged: (v) {
                          setState(() => _endRests = ParamRanges.endRests.clamp(v));
                        },
                        trainerActiveCount: (_isTrainerEnabled && !_isTrainerExpanded && totalPlayable >= 2)
                            ? clampedCount
                            : null,
                        trainerTotalCount: (_isTrainerEnabled && !_isTrainerExpanded && totalPlayable >= 2)
                            ? totalPlayable
                            : null,
                        trainerUnitLabel: 'beats',
                        onTrainerBadgeTapped: () => setState(() => _isTrainerExpanded = true),
                      ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  void _openTrackMenu() {
    final GpScore score = _score!;
    showGpxTrackMenu(
      context,
      tracks: score.tracks,
      selectedTrackIndex: _selectedTrackIndex,
      soloedTracks: _soloedTracks,
      mutedTracks: _mutedTracks,
      onSelectTrack: (i) {
        _stopPlayback(resetPosition: true);
        setState(() {
          _selectedTrackIndex = i;
          _selectionStart = -1;
          _selectionEnd = -1;
          _tapAnchorIndex = null;
          _trainerNoteCount = 1;
        });
      },
      onToggleSolo: (i) {
        setState(() {
          if (_soloedTracks.contains(i)) {
            _soloedTracks.remove(i);
          } else {
            _soloedTracks.add(i);
            _mutedTracks.remove(i);
          }
        });
        _scheduler.refreshAudibility();
      },
      onToggleMute: (i) {
        setState(() {
          if (_mutedTracks.contains(i)) {
            _mutedTracks.remove(i);
          } else {
            _mutedTracks.add(i);
            _soloedTracks.remove(i);
          }
        });
        _scheduler.refreshAudibility();
      },
    );
  }

  Widget _buildTabPanel(List<GpBeat> beats) {
    final GpScore score = _score!;
    final GpTrack track = score.tracks[_selectedTrackIndex];
    final String timeSig = score.masterBars.isNotEmpty
        ? '${score.masterBars.first.numerator}/${score.masterBars.first.denominator}'
        : 'Auto';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade800),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey.shade900,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              border: Border(bottom: BorderSide(color: Colors.blueGrey.shade800)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Time Signature: $timeSig | Tempo: ${score.tempo}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.amberAccent, fontWeight: FontWeight.bold),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Bars/Row: ', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    IconButton(
                      tooltip: 'Fewer bars per row',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                      icon: const Icon(Icons.remove_circle_outline, size: 20, color: Colors.white70),
                      onPressed: _measuresPerLine > 1 ? () => setState(() => _measuresPerLine--) : null,
                    ),
                    Text('$_measuresPerLine', style: const TextStyle(fontSize: 12, color: Colors.white)),
                    IconButton(
                      tooltip: 'More bars per row',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                      icon: const Icon(Icons.add_circle_outline, size: 20, color: Colors.white70),
                      onPressed: _measuresPerLine < 12 ? () => setState(() => _measuresPerLine++) : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: InteractiveTabDisplay(
                sequence: beats,
                notesPerMeasure: score.notesPerMeasure,
                measuresPerLine: _measuresPerLine <= 0 ? 999 : _measuresPerLine,
                currentPlayingIndex: -1,
                playingIndexNotifier: _playingIndexNotifier,
                selectionStart: _selectionStart,
                selectionEnd: _selectionEnd,
                trainerEndIndex: _isTrainerEnabled ? _trainerRange.endIndexForCount(_trainerNoteCount) : -1,
                tuningStr: 'Standard E',
                onBeatTapped: _onBeatTapped,
                measureEndIndices: track.measureEndIndices,
                masterBars: score.masterBars,
                stringCount: track.stringCount,
                stringLabels: track.isPercussion
                    ? const ['CY', 'HH', 'T', 'SN', 'FT', 'BD']
                    : tuningLabels(track.tuning),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
