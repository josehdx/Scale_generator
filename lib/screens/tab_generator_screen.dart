// [atomic:ui_honesty_stage5_of_5]
// [atomic:policy_exclusions_stage2]
// [atomic:extra_scales_and_greyout_rules]
// [atomic:stage1_context_disabled_controls]
// [atomic:trainer_gp_viewer_stage2]
// [atomic:trainer_selection_stage1]
// [atomic:option4_stage2_accent_grouping_ui]
// [atomic:dynamic_fret_label]
// [atomic:patch_stage_c]
// [atomic:patch_stage_b]
// [atomic:patch_stage_a]
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/gp_beat.dart';
import '../models/lick_preset.dart';
import '../models/motif_token.dart';
import '../models/param_ranges.dart';
import '../models/preset_sanitizer.dart';
import '../models/studio_systems.dart';
import '../scale_engine.dart';
import '../services/midi_service.dart';
import '../services/playback_scheduler.dart';
import '../services/preset_storage_service.dart';
import '../utils/direction_rules.dart';
import '../utils/field_validators.dart';
import '../services/gp_writer_service.dart';
import '../utils/gp_timeline.dart';
import '../utils/accent_grouping.dart';
import '../utils/lick_length.dart';
import '../utils/time_signature.dart';
import '../utils/note_trainer_helper.dart';
import '../utils/studio_control_rules.dart';
import '../utils/nps_profile.dart';
import '../utils/tab_sequence_builder.dart';
import '../widgets/interactive_fretboard.dart';
import '../widgets/playback_control_bar.dart';
import '../widgets/studio/studio_components.dart';
import '../widgets/studio/theory_section.dart';
import '../widgets/studio/pathways_section.dart';
import '../widgets/studio/formatting_section.dart';
import '../widgets/studio/tab_output_section.dart';
import '../widgets/studio/note_trainer_section.dart';
import '../widgets/studio/studio_dialogs.dart';
// [atomic:stage2_note_trainer_studio]
import 'saved_presets_screen.dart';
import 'gpx_tab_screen.dart';

class KeepAliveWrapper extends StatefulWidget {
  final Widget child;
  const KeepAliveWrapper({super.key, required this.child});
  @override
  State<KeepAliveWrapper> createState() => _KeepAliveWrapperState();
}

class _KeepAliveWrapperState extends State<KeepAliveWrapper> with AutomaticKeepAliveClientMixin {
  @override bool get wantKeepAlive => true;
  @override Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class TabGeneratorScreen extends StatefulWidget {
  const TabGeneratorScreen({super.key});

  @override
  State<TabGeneratorScreen> createState() => _TabGeneratorScreenState();
}

/// What the scheduler is currently playing (snapshot, so editing the tab while
/// it plays cannot change what is heard).
class _PlayContext {
  final List<List<int>> seq;
  final List<bool> accentFlags;
  final bool isPreview;
  final String? key, scale, tuning;
  const _PlayContext(this.seq, this.accentFlags, this.isPreview, this.key, this.scale, this.tuning);
}

class _TabGeneratorScreenState extends State<TabGeneratorScreen> with WidgetsBindingObserver {
  final ScaleEngine _engine = ScaleEngine();
  final MidiService _midiService = MidiService();
  final PresetStorageService _storage = PresetStorageService();
  late final TabSequenceBuilder _builder;
  late final PlaybackScheduler _scheduler = PlaybackScheduler(MidiServiceSink(_midiService));

  late PageController _pageController;
  int _selectedPageIndex = 0;
  bool _isPlaying = false;
  bool _isPreviewPlaying = false;
  bool _isPreviewLooping = false;
  String? _previewPresetId;
  bool _isMidiReady = false;
  bool _isLooping = false;
  bool _instrumentOverridden = false;
  _PlayContext? _playCtx;
  int _playTempo = 120;

  bool _isFretboardVisible = true;
  bool _useFlats = false;
  bool _isTheoryExpanded = false;
  bool _isPathwaysExpanded = false;
  bool _isFormattingExpanded = false;
  bool _isTabExpanded = true;
  bool _isTrainerExpanded = false;
  bool _isTrainerEnabled = false;
  int _trainerNoteCount = 1;
  int _fullSequenceNoteCount = 0;
  final ValueNotifier<int> _gpTrainerOpenSignal = ValueNotifier<int>(0);

  final ScrollController _fretboardScrollController = ScrollController();
  final ValueNotifier<Map<String, dynamic>?> _activeNoteNotifier = ValueNotifier(null);

  int _selectionStart = -1;
  int _selectionEnd = -1;
  int? _tapAnchorIndex;

  bool get _hasSelectedGroup =>
      _selectionStart != -1 &&
      _selectionEnd != -1 &&
      _selectionStart != _selectionEnd;

  NoteTrainerRange? get _activeStudioTrainerRange {
    if (_selectedSystem == StudioSystems.manual || _currentSequence.isEmpty) {
      return null;
    }
    return NoteTrainerHelper.fromStudioScope(
      _currentSequence,
      selectionStart: _selectionStart,
      selectionEnd: _selectionEnd,
    );
  }

  int _selectedInstrumentIndex = 27;

  // State Values
  String _selectedKey = "C";
  String _selectedScale = "Minor Pentatonic";
  String _selectedTuning = "Standard E";
  int _startFret = 8;

  String _selectedSystem = StudioSystems.fretWindow;
  int _startString = 6;
  int _endString = 1;
  int _singleStringTarget = 1;
  String _customNpsProfile = "3,4,3,4,3,3";

  /// The NPS text, parsed. The first number is string 1 (high e), the last is
  /// string 6 (low E). While the text is invalid the tab keeps the last valid
  /// profile ([_customNpsProfile]) instead of silently changing shape.
  NpsProfile _npsParsed = NpsProfile.parse("3,4,3,4,3,3");

  /// Notices about the NPS run (notes lost above fret 24, skipped scale notes).
  List<String> _npsWarnings = const [];

  /// Feedback for the free-text fields: what the generator skips or changes.
  String? _rhythmWarning;
  String? _accentWarning;
  String? _indexWarning;

  /// How many Low / High notes exist, and which typed motif notes repeat a
  /// short string's last note.
  int? _motifPaletteSize;
  String? _motifWarning;
  int? _baseNoteCountForRules;
  Map<int, Set<int>> _activeBoxFrets = const {};
  Map<int, Set<int>> _manualAuthoredFrets = const {};
  bool _hasCompletedInitialLoad = false;
  final TextEditingController _manualTabController = TextEditingController(text: "6:5, 6:8, 5:5, 5:7");
  String _manualSelectedDuration = "16th";

  String _selectedPathway = "Custom Motif Builder";
  String _selectedDirection = "Ascend -> Descend";
  List<MotifToken> _motifTokens = [];
  final TextEditingController _customSequenceController = TextEditingController(text: "1, 2, 3, 4, 5, 6, 7, 8");

  int _breakInterval = 0;
  int _breakLength = 4;
  int _endRests = 0;
  int _measuresPerLine = 1;
  int _patternMultiplier = 1;
  int _tempo = 120;
  String _selectedRhythmPattern = "Straight 16ths";
  String _selectedTimeSignature = "Auto";
  String _selectedAccentGrouping = AccentGrouping.autoLick;

  final TextEditingController _customRhythmController = TextEditingController(text: "16,16,8");
  final TextEditingController _customAccentController = TextEditingController(text: "1,0,0,0");

  String _generatedTab = "Generating tab...";
  List<List<int>> _currentSequence = [];

  /// Beats of [_currentSequence]. Built once per generation: a new list on every
  /// build made the tab view rebuild and reset its scroll position.
  List<GpBeat> _currentBeats = const [];
  List<LickPreset> _savedPresets = [];

  /// The Saved Presets screen's last "Sort by" choice, restored from disk on
  /// startup (defaults match SavedPresetsScreen's own defaults until loaded).
  String _savedPresetsSortBy = 'Creation Date';
  bool _savedPresetsSortAscending = true;

  final List<String> _systems = [StudioSystems.fretWindow, StudioSystems.threeNps, StudioSystems.customNps, StudioSystems.singleString, StudioSystems.manual];
  final List<String> _pathways = ["Straight Linear", "3-Step Triplet", "4-Step 16th", "Note Skipping", "Custom Motif Builder", "Custom Sequence (Indices)"];
  final List<String> _directions = ["Ascend -> Descend", "Descend -> Ascend", "One-Way (Ascend)", "One-Way (Descend)"];
  final List<String> _rhythmPatterns = ["Straight 16ths", "Straight 8ths", "Gallop (8-16-16)", "Reverse Gallop (16-16-8)", "Syncopated (16-8-16)", "Custom Pattern"];
  final List<String> _timeSignatures = ["Auto", "2/4", "3/4", "4/4", "5/4", "6/4", "7/4", "9/4", "12/4", "3/8", "5/8", "6/8", "7/8", "9/8", "12/8"];
  final Map<String, int> _guitarSounds = {"Clean Electric": 27, "Steel Acoustic": 25, "Jazz Electric": 26, "Nylon Acoustic": 24};

  /// Notes in one lick: what the accent pattern spans and what "X Pattern"
  /// repeats (motif tokens, typed indices, triplet; otherwise 4). The time
  /// signature does not change it.
  int get _lickLength => LickLength.of(
        system: _selectedSystem,
        pathway: _selectedPathway,
        motifTokens: _motifTokens.length,
        indexCount: LickLength.countTokens(_customSequenceController.text),
      );

  int? get _accentTargetLength => AccentGrouping.targetLength(
        mode: _selectedAccentGrouping,
        system: _selectedSystem,
        pathway: _selectedPathway,
        motifTokens: _motifTokens.length,
        indexCount: LickLength.countTokens(_customSequenceController.text),
        timeSignature: _selectedTimeSignature,
        customNps: _customNpsProfile,
        startString: _startString,
        endString: _endString,
      );

  /// Notes in one bar when the time signature is "Auto" and the pathway defines
  /// a cycle (motif / triplet / index sequence); null otherwise.
  int? get _autoNotes {
    if (_selectedTimeSignature != "Auto" || _selectedSystem == "Manual Entry") return null;
    if (_selectedPathway == "3-Step Triplet") return 3;
    if (_selectedPathway == "Custom Motif Builder") return _motifTokens.isNotEmpty ? _motifTokens.length : null;
    if (_selectedPathway == "Custom Sequence (Indices)") {
      final int n = _customSequenceController.text.split(',').where((e) => e.trim().isNotEmpty).length;
      return n > 0 ? n : null;
    }
    return null;
  }

  /// The selected signature ("6/8"), "10 notes per bar" for a 10-note motif on
  /// Auto, or "4/4".
  String get _autoTimeSignature {
    final TimeSig? sig = TimeSig.parse(_selectedTimeSignature);
    if (sig != null) return sig.label;
    final int? n = _autoNotes;
    return n != null ? "$n notes per bar" : "4/4";
  }

  int get _notesPerMeasure => _builder.calculateNotesPerMeasure(
        _selectedTimeSignature, _selectedRhythmPattern,
        customRhythm: _customRhythmController.text, autoNotes: _autoNotes,
      );

  List<String> get _activePattern =>
      _builder.parsePatternString(_selectedRhythmPattern, customRhythmOverride: _customRhythmController.text);

  String get _currentNps => _builder.notesPerSecond(_tempo, _activePattern).toStringAsFixed(1);

  /// Speed of the fastest note, only when it differs from the average.
  String? get _peakNps {
    final String peak = _builder.peakNotesPerSecond(_tempo, _activePattern).toStringAsFixed(1);
    return peak == _currentNps ? null : peak;
  }

  final Map<int, Timer> _auditionTimers = {};

  void _handleExternalMidiStop() {
    if (_isPlaying || _isPreviewPlaying || _scheduler.isRunning) {
      _stopPlayback();
    }
  }

  void _openGpViewerTrainer() {
    _midiService.stopAllPlayback();
    _gpTrainerOpenSignal.value++;
    _pageController.animateToPage(
      2,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _openStudioTrainer() {
    _midiService.stopAllPlayback();
    setState(() {
      _isTabExpanded = true;
      _isTrainerExpanded = true;
    });
    _pageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _cancelAuditionNotes() {
    if (_auditionTimers.isEmpty) return;
    for (final MapEntry<int, Timer> entry in _auditionTimers.entries) {
      entry.value.cancel();
      _midiService.stopNote(key: entry.key);
    }
    _auditionTimers.clear();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _midiService.registerStopListener(_handleExternalMidiStop);
    _builder = TabSequenceBuilder(engine: _engine);
    _pageController = PageController(initialPage: _selectedPageIndex);
    _scheduler.onBeat = _onStudioBeat;
    _scheduler.onFinished = _onStudioFinished;
    _initMidi();
    _loadPresetsFromDisk();
    _loadSortPrefsFromDisk();

    "L2,L1,L2,H1,H2,H1,L2,L1,L2,L1".split(',').forEach((t) {
      _motifTokens.add(MotifToken(UniqueKey().toString(), t));
    });

    _loadSessionFromDisk();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _cancelAuditionNotes();
      _midiService.stopAllPlayback();
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _storage.flushSession();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midiService.unregisterStopListener(_handleExternalMidiStop);
    _cancelAuditionNotes();
    _stopPlayback(notify: false); // setState during dispose throws
    _scheduler.dispose();
    _generateDebounce?.cancel();
    _storage.flushSession();
    _pageController.dispose();
    _fretboardScrollController.dispose();
    _activeNoteNotifier.dispose();
    _gpTrainerOpenSignal.dispose();
    _customRhythmController.dispose();
    _customAccentController.dispose();
    _customSequenceController.dispose();
    _manualTabController.dispose();
    super.dispose();
  }

  Future<void> _initMidi() async {
    await _midiService.init();
    if (mounted) {
      setState(() => _isMidiReady = _midiService.isReady);
    }
  }

  void _showMessage(String text, {bool error = false, SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text),
      backgroundColor: error ? Colors.redAccent : null,
      action: action,
    ));
  }

  // --- Interaction Logics ---
  /// Systems where the motif is laid out over string pairs, so a flipped sweep
  /// means the motif should be mirrored. (Single String and Manual Entry do not.)
  bool get _mirrorsMotif => _selectedSystem != StudioSystems.singleString && _selectedSystem != StudioSystems.manual;

  /// Reverses the motif for the opposite sweep. Only called when the sweep
  /// really flipped, and it says so with an UNDO (it used to reverse silently on
  /// every direction change, even ones that did not flip anything).
  void _mirrorMotif() {
    if (_motifTokens.length < 2) return;
    final List<MotifToken> before = List<MotifToken>.of(_motifTokens);
    setState(() => _motifTokens = _motifTokens.reversed.toList());
    _showMessage('Motif mirrored for the new direction', action: SnackBarAction(
      label: 'UNDO',
      onPressed: () {
        setState(() => _motifTokens = before);
        _generateTab();
      },
    ));
  }

  /// The STRINGS decide which way the run sweeps; the direction text is kept in
  /// agreement with them. Changing Start, End or swapping all come through here.
  void _setStringRange(int start, int end) {
    final bool? before = DirectionRules.stringsAscend(_startString, _endString);
    final bool? after = DirectionRules.stringsAscend(start, end);
    final bool flipped = before != null && after != null && before != after;
    final String prevPathway = _selectedPathway;
    final String nextPathway = StudioControlRules.resolvePathway(
      current: _selectedPathway,
      system: _selectedSystem,
      startString: start,
      endString: end,
    );
    setState(() {
      _startString = start;
      _endString = end;
      _selectedPathway = nextPathway;
      _selectedDirection = StudioControlRules.resolveDirection(
        current: DirectionRules.matching(_selectedDirection, start, end),
        system: _selectedSystem,
        startString: start,
        endString: end,
      );
    });
    if (flipped && _mirrorsMotif) {
      _mirrorMotif();
    } else if (prevPathway != nextPathway) {
      _showMessage('Pathway switched to "$nextPathway" (2-string motifs require two different strings).');
    }
    _generateTab();
  }

  /// Picking a direction that disagrees with the strings swaps them.
  void _onDirectionChanged(String newDir) {
    final bool? wantsUp = DirectionRules.startsAscending(newDir);
    final bool? stringsUp = DirectionRules.stringsAscend(_startString, _endString);
    final bool needsSwap = wantsUp != null && stringsUp != null && wantsUp != stringsUp;
    setState(() {
      _selectedDirection = newDir;
      if (needsSwap) {
        final int temp = _startString;
        _startString = _endString;
        _endString = temp;
      }
    });
    if (needsSwap && _mirrorsMotif) _mirrorMotif();
    _generateTab();
  }

  void _swapStrings() => _setStringRange(_endString, _startString);

  // --- Storage Operations ---
  Future<void> _loadPresetsFromDisk() async {
    final list = await _storage.loadPresets();
    if (!mounted) return;
    setState(() => _savedPresets = list);
    if (_storage.lastSkippedCount > 0) {
      _showMessage('${_storage.lastSkippedCount} saved preset(s) could not be read and were skipped.', error: true);
    }
  }

  /// Restores the "Sort by" choice from the Saved Presets screen so it is the
  /// same one that was selected the last time the app was closed.
  Future<void> _loadSortPrefsFromDisk() async {
    final (String sortBy, bool ascending) = await _storage.loadSortPrefs();
    if (!mounted) return;
    setState(() {
      _savedPresetsSortBy = sortBy;
      _savedPresetsSortAscending = ascending;
    });
  }

  Future<void> _loadSessionFromDisk() async {
    final preset = await _storage.loadSession();
    if (preset != null && mounted) {
      _loadPreset(preset);
    } else {
      _generateTab();
    }
  }

  Future<void> _saveSessionToDisk() async {
    await _storage.saveSession(_createPresetObject("Auto-Save"));
  }

  LickPreset _createPresetObject(String name) {
    return LickPreset(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      key: _selectedKey, scale: _selectedScale, tuning: _selectedTuning,
      system: _selectedSystem,
      fragment: _selectedSystem == "Single String Horizontal" ? _singleStringTarget.toString() : "$_startString-$_endString",
      customNps: _customNpsProfile,
      startFret: _startFret,
      pathway: _selectedPathway, direction: _selectedDirection,
      motifString: _selectedPathway == "Custom Sequence (Indices)" ? _customSequenceController.text : _motifTokens.map((e) => e.value).join(','),
      rhythm: _selectedRhythmPattern, customRhythmString: _customRhythmController.text,
      customAccentString: _customAccentController.text,
      accentGrouping: _selectedAccentGrouping,
      timeSignature: _selectedTimeSignature, tempo: _tempo,
      measuresPerLine: _measuresPerLine, breakInterval: _breakInterval,
      breakLength: _breakLength, endRests: _endRests,
      manualTabString: _manualTabController.text,
      tabOutput: _generatedTab,
      instrumentIndex: _selectedInstrumentIndex,
      patternMultiplier: _patternMultiplier,
      createdAt: DateTime.now(),
    );
  }

  /// Every dropdown value must exist in its list and every number must be in
  /// range, otherwise one bad preset red-screens the whole studio.
  LickPreset _sanitize(LickPreset p) {
    final LickPreset fields = PresetSanitizer.sanitizeFields(
      p,
      keys: _engine.noteMap.keys.toSet(),
      scales: _engine.scaleFormulas.keys.toSet(),
      tunings: _engine.tunings.keys.toSet(),
      systems: _systems.toSet(),
      pathways: _pathways.toSet(),
      directions: _directions.toSet(),
      timeSignatures: _timeSignatures.toSet(),
      rhythms: _rhythmPatterns.toSet(),
      instrumentIndexes: _guitarSounds.values.toSet(),
      accentGroupings: AccentGrouping.allSet,
    );
    return PresetSanitizer.validateAndSanitize(fields).$1;
  }

  /// Builds a .gp file from [preset]'s own generated sequence (not the
  /// currently-edited one in the studio) and shares it. A separate ScaleEngine
  /// is used so this never disturbs the tuning the studio has set up for the
  /// lick the user is actively working on.
  Future<void> _exportPresetAsGp(LickPreset preset) async {
    try {
      final LickPreset sanitized = _sanitize(preset);
      final TabSequenceBuilder exportBuilder = TabSequenceBuilder(engine: ScaleEngine());
      final List<List<int>> sequence = exportBuilder.buildSequenceForPreset(sanitized);
      final List<int> bytes = GpWriterService.build(sanitized, sequence, exportBuilder);
      await _storage.exportPresetAsGp(
        GpWriterService.fileNameFor(sanitized),
        bytes,
        sharePositionOrigin: _shareOrigin(),
      );
    } catch (e) {
      _showMessage('Could not save "${preset.name}" as a .gp file: $e', error: true);
    }
  }

  Future<void> _saveCurrentLick() async {
    _flushGenerate();
    if (_currentSequence.isEmpty) {
      _showMessage(StudioControlRules.emptySequenceActionReason);
      return;
    }
    final String suggestedName = _selectedScale == 'Chromatic'
        ? 'Chromatic Lick'
        : '$_selectedKey $_selectedScale Lick';
    String? name = await StudioDialogs.showSavePresetDialog(context, suggestedName);
    if (!mounted || name == null) return;
    setState(() => _savedPresets.insert(0, _createPresetObject(name)));
    await _storage.savePresets(_savedPresets);
    if (!mounted) return;
    _showMessage('Saved "$name" to Presets');
  }

  void _loadPreset(LickPreset raw) {
    final LickPreset p = _sanitize(raw);
    setState(() {
      _selectedSystem = p.system; _customNpsProfile = p.customNps;
      _selectedKey = p.key;
      _selectedScale = StudioControlRules.resolveScaleForSystem(
        currentScale: p.scale,
        system: _selectedSystem,
      );
      _selectedTuning = p.tuning;
      if (_selectedSystem == StudioSystems.manual) {
        _isFretboardVisible = true;
        _isTabExpanded = true;
      }
      _startFret = p.startFret;
      _npsParsed = NpsProfile.parse(_customNpsProfile);
      _selectedPathway = p.pathway; _selectedDirection = p.direction;

      if (p.system == StudioSystems.singleString) {
        _singleStringTarget = (int.tryParse(p.fragment) ?? 1).clamp(1, 6);
      } else if (p.fragment.contains('-')) {
        var parts = p.fragment.split('-');
        _startString = (int.tryParse(parts[0].trim()) ?? 6).clamp(1, 6);
        _endString = (parts.length > 1 ? (int.tryParse(parts[1].trim()) ?? 1) : 1).clamp(1, 6);
      } else {
        final bool desc = DirectionRules.startsAscending(p.direction) == false;
        _startString = desc ? 1 : 6;
        _endString = desc ? 6 : 1;
      }

      if (p.pathway == "Custom Sequence (Indices)") {
        _customSequenceController.text = p.motifString.isNotEmpty ? p.motifString : p.fragment;
        _motifTokens = [];
      } else {
        _motifTokens = p.motifString.split(',').where((s) => s.trim().isNotEmpty).map((s) => MotifToken(UniqueKey().toString(), s.trim())).toList();
      }

      _selectedRhythmPattern = p.rhythm;
      _customRhythmController.text = p.customRhythmString;
      _customAccentController.text = p.customAccentString;
      _selectedTimeSignature = p.timeSignature; _tempo = p.tempo;
      _selectedAccentGrouping = StudioControlRules.resolveAccentGrouping(
        current: p.accentGrouping,
        system: _selectedSystem,
        timeSignature: _selectedTimeSignature,
      );
      _selectedPathway = StudioControlRules.resolvePathway(
        current: _selectedPathway,
        system: _selectedSystem,
        startString: _startString,
        endString: _endString,
      );
      _selectedDirection = StudioControlRules.resolveDirection(
        current: _selectedDirection,
        system: _selectedSystem,
        startString: _startString,
        endString: _endString,
      );
      _measuresPerLine = p.measuresPerLine; _breakInterval = p.breakInterval;
      _patternMultiplier = p.patternMultiplier;
      _breakLength = p.breakLength; _endRests = p.endRests;
      _manualTabController.text = p.manualTabString;

      _isTrainerEnabled = false;
      _trainerNoteCount = 1;
      _selectionStart = -1; _selectionEnd = -1; _tapAnchorIndex = null;
      _lastSyncedLickLength = -1; // the preset's accent is kept as saved (see _syncAccentToLick)
    });
    _changeGuitarSound(p.instrumentIndex); // calls setState itself: keep it outside
    _generateTab();
    if (_selectedPageIndex != 0) _pageController.animateToPage(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  Future<void> _importPresets() async {
    try {
      final List<LickPreset>? imported = await _storage.importPresets();
      if (imported == null) return; // cancelled
      setState(() {
        for (var preset in imported) {
          if (!_savedPresets.any((existing) => existing.id == preset.id)) _savedPresets.add(preset);
        }
        _savedPresets.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      });
      await _storage.savePresets(_savedPresets);
      final int skipped = _storage.lastSkippedCount;
      _showMessage(skipped > 0 ? 'Imported ${imported.length} presets ($skipped unreadable skipped).' : 'Imported ${imported.length} presets.');
    } catch (e) {
      _showMessage("Import failed. The file is not a valid preset list.", error: true);
    }
  }

  /// Lick length the accent field was last matched to; -1 = not yet (start-up
  /// and preset load: only the automatic pattern is rewritten then).
  int _lastSyncedLickLength = -1;

  /// Keeps the accent pattern one value per note of the lick: "automatically
  /// adds 10 digits when the motif has 10 tokens". Runs only when the lick
  /// length CHANGES, never while the user is typing in the accent field (it
  /// used to rewrite the field on every regeneration). The automatic pattern
  /// ("1,0,0,...") is regenerated; a pattern the user designed is padded with 0
  /// or cut, but only when the lick changed after start-up.
  void _syncAccentToLick() {
    final int? target = _accentTargetLength;
    if (target == null) {
      _lastSyncedLickLength = -2;
      return;
    }
    final bool targetChanged = _lastSyncedLickLength != -1 && _lastSyncedLickLength != -2;
    final String text = _customAccentController.text;
    String? next;
    if (LickLength.isAutoAccent(text)) {
      next = LickLength.autoAccent(target);
    } else if (targetChanged) {
      next = LickLength.resizeAccent(text, target);
    }
    if (next != null && next != text) _customAccentController.text = next;
    _lastSyncedLickLength = target;
  }

  // --- Debounced regeneration ---

  Timer? _generateDebounce;
  bool _pendingStopPlayback = false;

  /// For text fields and held steppers: regenerate once input pauses instead of
  /// on every keystroke / tick (each regeneration rebuilds the screen and tab).
  /// [stopPlayback] false keeps audio running (tempo changes).
  void _generateTabDebounced({bool stopPlayback = true, Duration delay = const Duration(milliseconds: 350)}) {
    _pendingStopPlayback = _pendingStopPlayback || stopPlayback;
    _generateDebounce?.cancel();
    _generateDebounce = Timer(delay, () {
      if (!mounted) return;
      final bool stop = _pendingStopPlayback;
      _pendingStopPlayback = false;
      _generateTab(stopPlayback: stop);
    });
  }

  /// Runs a pending debounced regeneration now. Called before anything that
  /// reads the generated tab (play, copy, save) so it never sees stale notes.
  void _flushGenerate() {
    if (_generateDebounce?.isActive ?? false) {
      _generateDebounce!.cancel();
      final bool stop = _pendingStopPlayback;
      _pendingStopPlayback = false;
      _generateTab(stopPlayback: stop);
    }
  }

  // --- NPS profile ---

  /// Called on every edit of the NPS field. A valid profile regenerates the tab;
  /// an invalid one only shows the error and keeps the last valid tab.
  void _onNpsTextChanged(String text) {
    final NpsProfile parsed = NpsProfile.parse(text);
    setState(() => _npsParsed = parsed);
    if (!parsed.isValid) return;
    _customNpsProfile = parsed.canonical;
    _generateTab();
  }

  /// Human readable notices for the current notes-per-string run.
  List<String> _npsWarningsFor(LickPreset preset) {
    final NpsFit? fit = _builder.analyzeNpsFit(preset);
    if (fit == null) return const [];
    final List<String> out = [];
    if (fit.isShort) {
      final String which = fit.shortStrings
          .map((int s) => '${NpsProfile.stringNames[s - 1]} ${fit.generated[s]} of ${fit.requested[s]}')
          .join(', ');
      out.add('Only ${fit.generatedTotal} of ${fit.requestedTotal} notes fit below fret 24 ($which). Lower the start fret.');
    }
    if (fit.hasGaps) {
      final List<int> first = fit.gaps.first;
      out.add('${fit.skippedTotal} scale note(s) are skipped (first gap: string ${first[0]} to string ${first[1]}). Give string ${first[0]} more notes.');
    }
    return out;
  }

  // --- Tab Generation ---
  void _generateTab({bool stopPlayback = true}) {
    if (stopPlayback) _stopPlayback();

    final int desiredAccentSync = _accentTargetLength ?? -2;
    if (desiredAccentSync != _lastSyncedLickLength) _syncAccentToLick();
    LickPreset currentState = _createPresetObject("temp");

    // Always build the full sequence so Copy Output, Save Preset, and the tab
    // view remain complete even while Note-by-Note Trainer slices audio.
    List<List<int>> sequence = _builder.buildSequenceForPreset(
      currentState,
      selectionStart: _selectionStart,
      selectionEnd: _selectionEnd,
    );

    final int? flattenedBaseCount = _selectedSystem == StudioSystems.manual
        ? null
        : _builder.lastFlattenedNoteCount;
    String? autoFallbackNotice;
    if (flattenedBaseCount != null) {
      final String resolvedPathway = StudioControlRules.resolvePathway(
        current: _selectedPathway,
        system: _selectedSystem,
        startString: _startString,
        endString: _endString,
        baseNoteCount: flattenedBaseCount,
      );
      final String resolvedDirection = StudioControlRules.resolveDirection(
        current: _selectedDirection,
        system: _selectedSystem,
        startString: _startString,
        endString: _endString,
        baseNoteCount: flattenedBaseCount,
      );
      if (resolvedPathway != _selectedPathway || resolvedDirection != _selectedDirection) {
        if (resolvedPathway != _selectedPathway) {
          autoFallbackNotice =
              'Pathway switched to "$resolvedPathway" (only $flattenedBaseCount scale note(s) fit in this range).';
        }
        _selectedPathway = resolvedPathway;
        _selectedDirection = resolvedDirection;
        final int nextAccentSync = _accentTargetLength ?? -2;
        if (nextAccentSync != _lastSyncedLickLength) _syncAccentToLick();
        currentState = _createPresetObject("temp");
        sequence = _builder.buildSequenceForPreset(
          currentState,
          selectionStart: _selectionStart,
          selectionEnd: _selectionEnd,
        );
      }
    }

    final int totalPlayableNotes = _selectedSystem == StudioSystems.manual
        ? 0
        : _builder.lastFullPlayableCount;

    int nextSelStart = _selectionStart;
    int nextSelEnd = _selectionEnd;
    int? nextTapAnchor = _tapAnchorIndex;
    if (nextSelEnd >= sequence.length || nextSelStart >= sequence.length) {
      nextSelStart = -1;
      nextSelEnd = -1;
      nextTapAnchor = null;
    }

    int effectiveTrainerTotal = totalPlayableNotes;
    if (_selectedSystem != StudioSystems.manual && nextSelStart != -1 && nextSelEnd != -1) {
      final NoteTrainerRange scopedRange = NoteTrainerHelper.fromStudioScope(
        sequence,
        selectionStart: nextSelStart,
        selectionEnd: nextSelEnd,
      );
      effectiveTrainerTotal = scopedRange.totalPlayable;
    }
    final int clampedTrainerCount =
        effectiveTrainerTotal > 0 ? _trainerNoteCount.clamp(1, effectiveTrainerTotal) : 1;

    final List<String> npsWarnings = _npsWarningsFor(currentState);
    final String? rhythmWarning = _selectedRhythmPattern == "Custom Pattern"
        ? FieldValidators.rhythm(_customRhythmController.text)
        : null;
    final String? accentWarning = FieldValidators.accent(_customAccentController.text);
    final String? indexWarning = (_selectedSystem != StudioSystems.manual && _selectedPathway == "Custom Sequence (Indices)")
        ? FieldValidators.indices(_customSequenceController.text, _builder.lastBaseNoteCount)
        : null;

    final MotifInfo? motifInfo = _builder.analyzeMotif(currentState);
    final MotifFit? motifFit = motifInfo?.fit;
    final String? motifWarning = (motifFit != null && motifFit.clamped > 0)
        ? '${motifFit.clampedTokens.map(PathwaysSection.prettyToken).join(', ')} go past the last note of a short string and repeat it '
            '(${motifFit.clamped} of ${motifFit.total} motif notes). Remove them or give those strings more notes.'
        : null;

    final Map<int, Set<int>> nextActiveBoxFrets = _selectedSystem == StudioSystems.manual
        ? const {}
        : {
            for (final MapEntry<int, Set<int>> e in _builder.lastActiveBoxFrets.entries)
              e.key: Set<int>.of(e.value),
          };
    final Map<int, Set<int>> nextManualFrets = {};
    if (_selectedSystem == StudioSystems.manual) {
      for (final List<int> n in sequence) {
        if (n.length >= 2 && n[0] >= 1 && n[0] <= 6 && n[1] >= 0 && n[1] <= 24) {
          nextManualFrets.putIfAbsent(n[0], () => <int>{}).add(n[1]);
        }
      }
    }

    final bool wasLoaded = _hasCompletedInitialLoad;
    _hasCompletedInitialLoad = true;

    setState(() {
      _baseNoteCountForRules = flattenedBaseCount;
      _activeBoxFrets = nextActiveBoxFrets;
      _manualAuthoredFrets = nextManualFrets;
      _motifPaletteSize = motifInfo?.maxNotes;
      _motifWarning = motifWarning;
      _npsWarnings = npsWarnings;
      _rhythmWarning = rhythmWarning;
      _accentWarning = accentWarning;
      _indexWarning = indexWarning;
      _fullSequenceNoteCount = totalPlayableNotes;
      _trainerNoteCount = clampedTrainerCount;
      if (effectiveTrainerTotal < 2 && _isTrainerEnabled) {
        _isTrainerEnabled = false;
      }
      _currentSequence = sequence;
      _currentBeats = _builder.sequenceToBeats(sequence, rhythmPattern: _activePattern);
      _selectionStart = nextSelStart;
      _selectionEnd = nextSelEnd;
      _tapAnchorIndex = nextTapAnchor;
      if (sequence.isEmpty) {
        _generatedTab = "  (No sequence generated. Add notes to begin.)";
        return;
      }

      _generatedTab = _builder.renderTab(currentState, _currentSequence);
    });
    if (wasLoaded && autoFallbackNotice != null) {
      final String msg = autoFallbackNotice;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showMessage(msg);
      });
    }
    _saveSessionToDisk();
  }

  // --- Playback ---
  void _changeGuitarSound(int instrumentIndex) async {
    setState(() => _selectedInstrumentIndex = instrumentIndex);
    await _midiService.selectInstrument(instrumentIndex);
    if (!mounted) return;
    _saveSessionToDisk();
  }

  /// Builds the schedule for [seq] between [startIdx] and [endIdx]. Note
  /// lengths come from the rhythm pattern (or a per-note `(8)` / `(Q)` marker in
  /// manual mode); `beatIndex` is the absolute index in [seq].
  List<bool> _buildAccentFlags(List<List<int>> seq, List<int> accents) {
    if (seq.isEmpty || accents.isEmpty) return const [];
    final List<bool> flags = List<bool>.filled(seq.length, false);
    int playableIdx = 0;
    for (int i = 0; i < seq.length; i++) {
      final List<int> note = seq[i];
      if (note[0] != -1 && note[1] != -1) {
        flags[i] = accents[playableIdx % accents.length] == 127;
        playableIdx++;
      }
    }
    return flags;
  }

  GpPlaybackPlan _studioPlan(
    List<List<int>> seq, int startIdx, int endIdx, int tempo,
    List<String> pattern, List<int> accents, Map<int, int> openStrings, {
    int extraEndRests = 0,
  }) {
    final List<ScheduledMidiEvent> events = [];
    double t = 0.0;
    int playableIdx = 0;
    for (int p = 0; p < startIdx && p < seq.length; p++) {
      if (seq[p][0] != -1 && seq[p][1] != -1) playableIdx++;
    }

    for (int i = startIdx; i <= endIdx; i++) {
      final List<int> note = seq[i];
      final double? perNote = note.length > 2 ? TabSequenceBuilder.durationCodeToBeats(note[2]) : null;
      final double beats = perNote ??
          (const {"Quarter": 1.0, "8th": 0.5, "16th": 0.25, "32nd": 0.125}[pattern[i % pattern.length]] ?? 0.25);
      final double dur = max(20.0, (60000.0 / tempo) * beats);

      events.add(ScheduledMidiEvent(
        timeMs: t, type: MidiEventType.marker, channel: 0, data1: 0,
        trackIndex: 0, beatIndex: i, isMainTrack: true, noteId: i,
      ));
      final int? open = (note[0] == -1 || note[1] == -1) ? null : openStrings[note[0]];
      if (open != null) {
        final int pitch = (open + note[1]).clamp(0, 127);
        final int velocity = accents[playableIdx % accents.length].clamp(1, 127);
        playableIdx++;
        events.add(ScheduledMidiEvent(
          timeMs: t, type: MidiEventType.noteOn, channel: 0, data1: pitch,
          data2: velocity,
          trackIndex: 0, beatIndex: i, isMainTrack: true, noteId: i,
        ));
        events.add(ScheduledMidiEvent(
          timeMs: t + dur, type: MidiEventType.noteOff, channel: 0, data1: pitch,
          trackIndex: 0, beatIndex: i, isMainTrack: true, noteId: i,
        ));
      }
      t += dur;
    }

    if (extraEndRests > 0) {
      events.add(ScheduledMidiEvent(
        timeMs: t, type: MidiEventType.marker, channel: 0, data1: 0,
        trackIndex: 0, beatIndex: -1, isMainTrack: true, noteId: endIdx + 1,
      ));
      for (int r = 0; r < extraEndRests; r++) {
        final double beats = const {
          "Quarter": 1.0,
          "8th": 0.5,
          "16th": 0.25,
          "32nd": 0.125,
        }[pattern[(endIdx + 1 + r) % pattern.length]] ?? 0.25;
        t += max(20.0, (60000.0 / tempo) * beats);
      }
    }

    events.sort();
    return GpPlaybackPlan(events, t, startIdx);
  }

  int _playCallCounter = 0;

  Future<void> _playLick({
    List<List<int>>? overrideSequence, int? overrideTempo, String? overrideRhythm,
    String? overrideCustomRhythm, String? overrideAccentPattern, String? overrideTuning,
    String? overrideKey, String? overrideScale, int? overrideInstrument, String? presetId
  }) async {
    if (!_midiService.isReady) return;
    _flushGenerate();
    final int playCall = ++_playCallCounter;
    final List<List<int>> seqToPlay = overrideSequence ?? _currentSequence;
    if (seqToPlay.isEmpty) return;

    final bool isPreview = presetId != null;
    _cancelAuditionNotes();
    _midiService.stopAllPlayback(except: _handleExternalMidiStop);
    _scheduler.stop();

    if (overrideInstrument != null && overrideInstrument != _selectedInstrumentIndex) {
      await _midiService.selectInstrument(overrideInstrument);
      _instrumentOverridden = true;
      if (playCall != _playCallCounter) return;
    }

    final int tempo = ParamRanges.tempo.clamp(overrideTempo ?? _tempo);
    final Map<int, int> openStrings = _engine.tunings[overrideTuning ?? _selectedTuning] ?? _engine.openStrings;
    final List<String> pattern = _builder.parsePatternString(overrideRhythm ?? _selectedRhythmPattern, customRhythmOverride: overrideCustomRhythm);
    final List<int> accents = _builder.parseAccentPattern(overrideAccentPattern ?? _customAccentController.text);

    int startIdx = 0;
    int endIdx = seqToPlay.length - 1;
    int extraEndRests = 0;
    if (!isPreview) {
      final StudioPlaybackSlice slice = NoteTrainerHelper.resolveStudioPlaybackSlice(
        seqToPlay,
        selectionStart: _selectionStart,
        selectionEnd: _selectionEnd,
        isTrainerEnabled: _isTrainerEnabled,
        isManualMode: _selectedSystem == StudioSystems.manual,
        trainerNoteCount: _trainerNoteCount,
        endRests: _endRests,
      );
      startIdx = slice.startIndex;
      endIdx = slice.endIndex;
      extraEndRests = slice.extraEndRests;
    }

    final GpPlaybackPlan plan = _studioPlan(
      seqToPlay,
      startIdx,
      endIdx,
      tempo,
      pattern.isEmpty ? const ["16th"] : pattern,
      accents,
      openStrings,
      extraEndRests: extraEndRests,
    );

    _playCtx = _PlayContext(seqToPlay, _buildAccentFlags(seqToPlay, accents), isPreview, overrideKey, overrideScale, overrideTuning);
    _playTempo = tempo;
    if (!mounted) return;
    setState(() {
      if (isPreview) {
        _isPreviewPlaying = true;
        _isPlaying = false;
        _previewPresetId = presetId;
      } else {
        _isPlaying = true;
        _isPreviewPlaying = false;
      }
    });
    _scheduler.speed = 1.0;
    await _scheduler.start(
      events: plan.events,
      durationMs: plan.durationMs,
      loop: isPreview ? _isPreviewLooping : _isLooping,
    );
  }

  void _onStudioBeat(int i) {
    final _PlayContext? ctx = _playCtx;
    if (ctx == null) return;
    if (i < 0 || i >= ctx.seq.length) {
      _activeNoteNotifier.value = null;
      return;
    }
    final List<int> note = ctx.seq[i];
    _activeNoteNotifier.value = {
      'string': note[0], 'fret': note[1], 'isPreview': ctx.isPreview, 'index': i,
      'previewKey': ctx.key, 'previewScale': ctx.scale, 'previewTuning': ctx.tuning,
      'isAccent': i < ctx.accentFlags.length && ctx.accentFlags[i],
    };
  }

  void _onStudioFinished() {
    if (!mounted) return;
    _activeNoteNotifier.value = null;
    setState(() {
      _isPlaying = false;
      _isPreviewPlaying = false;
    });
    _restoreInstrument();
  }

  void _restoreInstrument() {
    if (_instrumentOverridden) {
      _instrumentOverridden = false;
      _midiService.selectInstrument(_selectedInstrumentIndex);
    }
  }

  /// [notify] must be false when called from dispose().
  void _stopPlayback({bool notify = true}) {
    _cancelAuditionNotes();
    _scheduler.stop();
    _activeNoteNotifier.value = null;
    _isPlaying = false;
    _isPreviewPlaying = false;
    if (notify && mounted) setState(() {});
    _restoreInstrument();
  }

  /// Plays a fretboard cell for a moment (not while a lick is playing).
  void _auditionNote(int pitch) {
    if (!_midiService.isReady || _isPlaying || _isPreviewPlaying) return;
    final int key = pitch.clamp(0, 127).toInt();
    final Timer? existing = _auditionTimers.remove(key);
    if (existing != null) {
      existing.cancel();
      _midiService.stopNote(key: key);
    }
    _midiService.playNote(key: key, velocity: 100);
    _auditionTimers[key] = Timer(const Duration(milliseconds: 450), () {
      _auditionTimers.remove(key);
      if (!_isPlaying && !_isPreviewPlaying) {
        _midiService.stopNote(key: key);
      }
    });
  }

  /// iPad share sheets are popovers and need an anchor rectangle.
  Rect _shareOrigin() {
    final Size size = MediaQuery.of(context).size;
    return Rect.fromLTWH(size.width / 2, size.height / 2, 1, 1);
  }

  // --- Selection ---
  void _onBeatTapped(int index) {
    final bool wasPlaying = _isPlaying;
    final bool hadGroup = _hasSelectedGroup;
    setState(() {
      if (_selectionStart == -1 || _selectionStart != _selectionEnd) {
        // nothing selected, or a range: start a new selection
        _selectionStart = index;
        _selectionEnd = index;
        _tapAnchorIndex = index;
      } else {
        // A single note is selected. The anchor is null when that selection
        // came from the cursor arrows, which used to crash on `_tapAnchorIndex!`.
        final int anchor = _tapAnchorIndex ?? _selectionStart;
        final int rawStart = min(anchor, index);
        final int rawEnd = max(anchor, index);
        _selectionStart = rawStart;
        _selectionEnd = NoteTrainerHelper.trimTrailingStudioRests(
          _currentSequence,
          rawStart,
          rawEnd,
        );
      }
    });
    final bool groupCompleted = _hasSelectedGroup;
    if (_endRests > 0 || (_isTrainerEnabled && (groupCompleted || hadGroup != groupCompleted))) {
      _generateTab();
      if (wasPlaying && _isTrainerEnabled && groupCompleted) _playLick();
    }
  }

  void _clearSelection() {
    final bool wasPlaying = _isPlaying;
    final bool needsRegen = _isTrainerEnabled || _endRests > 0;
    setState(() {
      _selectionStart = -1;
      _selectionEnd = -1;
      _tapAnchorIndex = null;
    });
    if (needsRegen) {
      _generateTab();
      if (wasPlaying) _playLick();
    }
  }

  /// Second-tap on the red cross: resets resting sections back to zero and
  /// regenerates the tab so the rests disappear from the display.
  void _clearRests() {
    if (_endRests == 0) return;
    setState(() => _endRests = 0);
    _generateTab();
  }

  // --- Manual Handlers ---
  int _tokenAt(int seqIndex) {
    if (seqIndex < 0 || seqIndex >= _currentSequence.length) return -1;
    final List<int> n = _currentSequence[seqIndex];
    return n.length > 3 ? n[3] : -1;
  }

  int _firstIndexOfToken(int token) {
    for (int i = 0; i < _currentSequence.length; i++) {
      if (_tokenAt(i) == token) return i;
    }
    return -1;
  }

  /// Inserts [token] right after the cursor (single selected note), or at the
  /// end when there is no cursor. It used to always append.
  void _insertManualToken(String token) {
    final List<String> tokens = TabSequenceBuilder.manualTokens(_manualTabController.text);
    final bool hasCursor = _selectionStart != -1 && _selectionStart == _selectionEnd;
    int insertAt = tokens.length;
    if (hasCursor) {
      final int t = _tokenAt(_selectionEnd);
      if (t != -1) insertAt = min(t + 1, tokens.length);
    }
    tokens.insert(insertAt, token);
    _manualTabController.text = tokens.join(', ');
    _generateTab();
    if (hasCursor) {
      final int idx = _firstIndexOfToken(insertAt);
      if (idx != -1) {
        setState(() {
          _selectionStart = idx;
          _selectionEnd = idx;
          _tapAnchorIndex = null;
        });
      }
    }
  }

  void _handleFretboardTap(String? newKey, int str, int fret) {
    if (_selectedSystem != "Manual Entry") return;
    String newNote = "$str:$fret";
    // "6:5(8)" is understood by parseManualTab (it used to be dropped silently).
    if (_manualSelectedDuration == "8th" || _manualSelectedDuration == "Quarter") {
      newNote = "$newNote(${_manualSelectedDuration.substring(0, 1)})";
    }
    _insertManualToken(newNote);
  }

  void _moveCursor(int delta) {
    if (_currentSequence.isEmpty) return;
    setState(() {
      if (_selectionStart == -1) {
        _selectionStart = delta < 0 ? _currentSequence.length - 1 : 0;
      } else {
        _selectionStart = (_selectionStart + delta).clamp(0, _currentSequence.length - 1);
      }
      _selectionEnd = _selectionStart;
      _tapAnchorIndex = null;
    });
  }

  void _showManualDeleteMenu() async {
    final result = await StudioDialogs.showManualDeleteMenu(context, hasSelection: _selectionStart != -1 && _selectionEnd != -1);
    if (!mounted || result == null) return;

    final String before = _manualTabController.text;
    final List<String> tokens = TabSequenceBuilder.manualTokens(before);
    if (tokens.isEmpty) return;

    String message = '';
    if (result['action'] == 'clear') {
      _manualTabController.clear();
      message = 'Tab cleared';
    } else if (result['action'] == 'delete_selection') {
      // Selection indexes belong to the EXPANDED sequence (chords, repeats,
      // breaks); map them back to the tokens they came from.
      final int s = min(_selectionStart, _selectionEnd);
      final int e = max(_selectionStart, _selectionEnd);
      final Set<int> remove = {for (int i = s; i <= e; i++) if (_tokenAt(i) != -1) _tokenAt(i)};
      if (remove.isEmpty) {
        _showMessage('The selection contains no editable notes.');
        return;
      }
      final List<int> desc = remove.toList()..sort((a, b) => b.compareTo(a));
      for (final int t in desc) {
        if (t < tokens.length) tokens.removeAt(t);
      }
      _manualTabController.text = tokens.join(', ');
      _selectionStart = -1; _selectionEnd = -1; _tapAnchorIndex = null;
      message = 'Deleted ${remove.length} note(s)';
    } else if (result['action'] == 'backspace') {
      final int count = min((result['count'] as int?) ?? 1, tokens.length);
      tokens.removeRange(tokens.length - count, tokens.length);
      _manualTabController.text = tokens.join(', ');
      message = 'Deleted $count note(s)';
    }
    _generateTab();
    _showMessage(message, action: SnackBarAction(
      label: 'UNDO',
      onPressed: () {
        _manualTabController.text = before;
        _generateTab();
      },
    ));
  }

  /// "Interactive Fretboard" header row plus the fretboard itself.
  Widget _buildFretboardBlock() {
    final bool canToggleFretboard = StudioControlRules.isFretboardToggleEnabled(_selectedSystem);
    final bool isManual = _selectedSystem == StudioSystems.manual;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  "Interactive Fretboard",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                ),
              ),
              Tooltip(
                message: 'Show notes as sharps or flats',
                child: ChoiceChip(
                  label: Text(_useFlats ? '\u266D flats' : '\u266F sharps', style: const TextStyle(fontSize: 12)),
                  selected: _useFlats,
                  onSelected: (v) => setState(() => _useFlats = v),
                ),
              ),
              GestureDetector(
                key: const Key('toggle_fretboard_visibility_tap_guard'),
                behavior: HitTestBehavior.opaque,
                onTap: !canToggleFretboard
                    ? () => _showMessage(StudioControlRules.fretboardToggleDisabledReason)
                    : null,
                child: IconButton(
                  key: const Key('toggle_fretboard_visibility_button'),
                  tooltip: !canToggleFretboard
                      ? 'Fretboard stays visible in Manual Entry'
                      : (_isFretboardVisible ? 'Hide fretboard' : 'Show fretboard'),
                  onPressed: canToggleFretboard
                      ? () => setState(() => _isFretboardVisible = !_isFretboardVisible)
                      : null,
                  icon: Icon(
                    _isFretboardVisible ? Icons.visibility : Icons.visibility_off,
                    color: canToggleFretboard ? Colors.grey : Colors.white24,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_isFretboardVisible)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: InteractiveFretboard(
              engine: _engine,
              selectedKey: _selectedKey,
              selectedScale: _selectedScale,
              startFret: _startFret,
              selectedTuning: _selectedTuning,
              activeNoteNotifier: _activeNoteNotifier,
              isManualMode: isManual,
              activeZoneFrets: isManual ? null : _activeBoxFrets,
              manualAuthoredFrets: isManual ? _manualAuthoredFrets : null,
              scrollController: _fretboardScrollController,
              onNoteTapped: _handleFretboardTap,
              onPlayNote: _auditionNote,
              useFlats: _useFlats,
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  // --- Build ---
  @override
  Widget build(BuildContext context) {
    // True while the on-screen keyboard is showing.
    final bool keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bool manualMode = _selectedSystem == StudioSystems.manual;
    final String instrumentKey = _guitarSounds.entries
        .firstWhere((e) => e.value == _selectedInstrumentIndex, orElse: () => _guitarSounds.entries.first)
        .key;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Tab Generator Studio'),
        actions: [
          GestureDetector(
            key: const Key('appbar_save_preset_tap_guard'),
            behavior: HitTestBehavior.opaque,
            onTap: _currentSequence.isEmpty
                ? () => _showMessage(StudioControlRules.emptySequenceActionReason)
                : null,
            child: IconButton(
              key: const Key('appbar_save_preset_button'),
              icon: const Icon(Icons.bookmark_add_outlined),
              tooltip: _currentSequence.isNotEmpty ? 'Save Lick Preset' : 'Generate notes first to save',
              onPressed: _currentSequence.isNotEmpty ? _saveCurrentLick : null,
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          // scrolls horizontally instead of overflowing with large system text
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ChoiceChip(label: const Text("Main Studio"), selected: _selectedPageIndex == 0, onSelected: (s) { if (s) { _midiService.stopAllPlayback(); _pageController.animateToPage(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut); } }),
              const SizedBox(width: 16),
              ChoiceChip(label: const Text("Saved Presets"), selected: _selectedPageIndex == 1, onSelected: (s) { if (s) { _midiService.stopAllPlayback(); _pageController.animateToPage(1, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut); } }),
              const SizedBox(width: 16),
              ChoiceChip(label: const Text("GP Viewer"), selected: _selectedPageIndex == 2, onSelected: (s) { if (s) { _midiService.stopAllPlayback(); _pageController.animateToPage(2, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut); } }),
            ],
          ),
          ),
        ),
      ),
      body: PageView(
        controller: _pageController,
        // Pages are switched with the chips above. Swiping fought with the
        // horizontally scrolling tab views.
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (index) {
          setState(() => _selectedPageIndex = index);
          if (index != 0 && _isPlaying) _stopPlayback();
          if (index == 2 && _isPreviewPlaying) _stopPlayback();
          if (index != 2) _midiService.stopAllPlayback(except: _handleExternalMidiStop);
        },
        children: [
          KeepAliveWrapper(
            child: Column(
              children: [
                // Transport bar: pinned while the keyboard is closed. It has no text
                // fields, so it steps aside and gives the form the whole screen while
                // the keyboard is open - unless audio is playing (Stop must stay reachable).
                if (!keyboardOpen || _isPlaying) ...[
                  PlaybackControlBar(
                    isPlaying: _isPlaying,
                    isMidiReady: _isMidiReady,
                    isLooping: _isLooping,
                    hasSequence: _currentSequence.isNotEmpty,
                    hasSelection: _selectionStart != -1 && _selectionEnd != -1,
                    selectionStart: _selectionStart,
                    selectionEnd: _selectionEnd,
                    endRests: _endRests,
                    onEndRestsChanged: (v) {
                      setState(() => _endRests = ParamRanges.endRests.clamp(v));
                      _generateTab();
                    },
                    onPlay: _playLick,
                    onStop: _stopPlayback,
                    onToggleLoop: () {
                      setState(() => _isLooping = !_isLooping);
                      if (_isPlaying) _scheduler.loop = _isLooping;
                    },
                    onSave: _saveCurrentLick,
                    onCopy: () {
                      _flushGenerate();
                      Clipboard.setData(ClipboardData(text: _generatedTab));
                      _showMessage('Tab copied to clipboard');
                    },
                    onClearSelection: _clearSelection,
                    onClearRests: _clearRests,
                    hasRests: _endRests > 0,
                    singleSelectionIsCursor: manualMode,
                    trainerActiveCount: (_isTrainerEnabled &&
                            !manualMode &&
                            !_isTrainerExpanded &&
                            (_activeStudioTrainerRange?.totalPlayable ?? 0) >= 2)
                        ? _activeStudioTrainerRange!.clampCount(_trainerNoteCount)
                        : null,
                    trainerTotalCount: (_isTrainerEnabled &&
                            !manualMode &&
                            !_isTrainerExpanded &&
                            (_activeStudioTrainerRange?.totalPlayable ?? 0) >= 2)
                        ? _activeStudioTrainerRange!.totalPlayable
                        : null,
                    onTrainerBadgeTapped: () => setState(() => _isTrainerExpanded = true),
                  ),
                  const SizedBox(height: 4),
                ],
                // Manual Entry taps the fretboard constantly, so it stays pinned there;
                // Offstage keeps its scroll position while the keyboard is open.
                // In every other mode it scrolls with the form.
                if (manualMode) Offstage(offstage: keyboardOpen, child: _buildFretboardBlock()),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    // Dragging the form closes the keyboard.
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      children: [
                        if (!manualMode) _buildFretboardBlock(),
                        CollapsibleSection(
                          title: "  1. Theory & System",
                          statusBadge: !_isTheoryExpanded
                              ? (manualMode
                                  ? 'Manual'
                                  : (_selectedScale == 'Chromatic'
                                      ? 'Chromatic'
                                      : '$_selectedKey $_selectedScale'))
                              : null,
                          isExpanded: _isTheoryExpanded,
                          onToggle: () => setState(() => _isTheoryExpanded = !_isTheoryExpanded),
                          child: TheorySection(
                            isManualMode: _selectedSystem == "Manual Entry",
                            manualSelectedDuration: _manualSelectedDuration, selectedKey: _selectedKey, availableKeys: _engine.noteMap.keys.toList(),
                            selectedScale: _selectedScale, availableScales: _engine.scaleFormulas.keys.toList(), selectedTuning: _selectedTuning, availableTunings: _engine.tunings.keys.toList(),
                            selectedSystem: _selectedSystem, availableSystems: _systems, singleStringTarget: _singleStringTarget, startString: _startString,
                            endString: _endString, startFret: _startFret,
                            isDescending: DirectionRules.startsAscending(_selectedDirection) == false,
                            keyEnabled: StudioControlRules.isKeyEnabled(_selectedScale),
                            keyDisabledReason: StudioControlRules.keyDisabledReason(_selectedScale),
                            disabledSystems: StudioControlRules.disabledSystemsForScale(_selectedScale),
                            disabledSystemReasons: StudioControlRules.disabledSystemReasonsForScale(_selectedScale),
                            disabledScales: StudioControlRules.disabledScalesForSystem(_selectedSystem),
                            disabledScaleReason: StudioControlRules.disabledScaleReasonForSystem(_selectedSystem),
                            hasManualNotes: _currentSequence.isNotEmpty,
                            activeStrings: StudioControlRules.activeStringsForSystem(
                              system: _selectedSystem,
                              startString: _startString,
                              endString: _endString,
                              singleStringTarget: _singleStringTarget,
                            ),
                            npsParsed: _npsParsed, npsWarnings: _npsWarnings,
                            onCursorLeft: () => _moveCursor(-1),
                            onCursorRight: () => _moveCursor(1),
                            onInsertRest: () => _insertManualToken("r"),
                            onDeleteMenu: _showManualDeleteMenu,
                            onManualDurationChanged: (v) => setState(() => _manualSelectedDuration = v ?? "16th"),
                            onKeyChanged: (v) { setState(() => _selectedKey = v!); _generateTab(); },
                            onScaleChanged: (v) { setState(() => _selectedScale = v!); _generateTab(); },
                            onTuningChanged: (v) { setState(() => _selectedTuning = v!); _generateTab(); },
                            onSystemChanged: (v) {
                              final String nextSystem = v!;
                              final String prevScale = _selectedScale;
                              final String prevGrouping = _selectedAccentGrouping;
                              final String nextScale = StudioControlRules.resolveScaleForSystem(
                                currentScale: _selectedScale,
                                system: nextSystem,
                              );
                              final String nextGrouping = StudioControlRules.resolveAccentGrouping(
                                current: _selectedAccentGrouping,
                                system: nextSystem,
                                timeSignature: _selectedTimeSignature,
                              );
                              setState(() {
                                _selectedSystem = nextSystem;
                                if (nextSystem == "Manual Entry") {
                                  _isFretboardVisible = true;
                                  _isTabExpanded = true;
                                }
                                _selectedScale = nextScale;
                                _selectedAccentGrouping = nextGrouping;
                                _selectedPathway = StudioControlRules.resolvePathway(
                                  current: _selectedPathway,
                                  system: _selectedSystem,
                                  startString: _startString,
                                  endString: _endString,
                                );
                                _selectedDirection = StudioControlRules.resolveDirection(
                                  current: _selectedDirection,
                                  system: _selectedSystem,
                                  startString: _startString,
                                  endString: _endString,
                                );
                                _selectionStart = -1;
                                _selectionEnd = -1;
                                _tapAnchorIndex = null;
                              });
                              if (prevScale != nextScale) {
                                _showMessage('Scale switched to "$nextScale" (7th Arpeggios exceed 3NPS range).');
                              } else if (prevGrouping != nextGrouping) {
                                _showMessage('Accent Grouping switched to "$nextGrouping" for $nextSystem.');
                              }
                              _generateTab();
                            },
                            onSingleStringTargetChanged: (v) { setState(() => _singleStringTarget = int.parse(v!)); _generateTab(); },
                            onStartStringChanged: (v) => _setStringRange(int.parse(v!), _endString),
                            onEndStringChanged: (v) => _setStringRange(_startString, int.parse(v!)),
                            onSwapStrings: _swapStrings,
                            onCustomNpsChanged: _onNpsTextChanged,
                            onStartFretChanged: (v) { setState(() => _startFret = ParamRanges.startFret.clamp(v)); _generateTab(); },
                          ),
                        ),
                        if (_selectedSystem != "Manual Entry")
                          CollapsibleSection(
                            title: "  2. Pathways & Motifs",
                            statusBadge: !_isPathwaysExpanded ? _selectedPathway : null,
                            isExpanded: _isPathwaysExpanded,
                            onToggle: () => setState(() => _isPathwaysExpanded = !_isPathwaysExpanded),
                            child: PathwaysSection(
                              selectedPathway: _selectedPathway, availablePathways: _pathways, selectedDirection: _selectedDirection, availableDirections: _directions,
                              selectedSystem: _selectedSystem, motifTokens: _motifTokens, customSequenceController: _customSequenceController,
                              onPathwayChanged: (v) { setState(() => _selectedPathway = v!); _generateTab(); },
                              onDirectionChanged: (v) => _onDirectionChanged(v!),
                              onMotifAdded: (n) { setState(() => _motifTokens.add(MotifToken(UniqueKey().toString(), n))); _generateTab(); },
                              onMotifRemoved: (i) { setState(() => _motifTokens.removeAt(i)); _generateTab(); },
                              onMotifReordered: (o, n) { setState(() { _motifTokens.insert(n, _motifTokens.removeAt(o)); }); _generateTab(); },
                              onClearMotifs: () {
                                final saved = List<MotifToken>.of(_motifTokens);
                                setState(() => _motifTokens.clear());
                                _generateTab();
                                _showMessage('Motif cleared', action: SnackBarAction(label: 'UNDO', onPressed: () {
                                  setState(() => _motifTokens = saved);
                                  _generateTab();
                                }));
                              },
                              onCustomSequenceChanged: (_) => _generateTabDebounced(),
                              customSequenceWarning: _indexWarning,
                              motifPaletteSize: _motifPaletteSize, motifWarning: _motifWarning,
                              disabledPathways: StudioControlRules.disabledPathways(
                                system: _selectedSystem,
                                startString: _startString,
                                endString: _endString,
                                baseNoteCount: _baseNoteCountForRules,
                              ),
                              disabledPathwayReasons: StudioControlRules.disabledPathwayReasons(
                                system: _selectedSystem,
                                startString: _startString,
                                endString: _endString,
                                baseNoteCount: _baseNoteCountForRules,
                              ),
                              disabledDirections: StudioControlRules.disabledDirections(
                                system: _selectedSystem,
                                startString: _startString,
                                endString: _endString,
                                baseNoteCount: _baseNoteCountForRules,
                              ),
                              disabledDirectionReasons: StudioControlRules.disabledDirectionReasons(
                                system: _selectedSystem,
                                startString: _startString,
                                endString: _endString,
                                baseNoteCount: _baseNoteCountForRules,
                              ),
                              disabledHint: StudioControlRules.pathwaySectionHint(
                                system: _selectedSystem,
                                startString: _startString,
                                endString: _endString,
                                baseNoteCount: _baseNoteCountForRules,
                              ),
                            ),
                          ),
                        CollapsibleSection(
                          title: _selectedSystem == "Manual Entry" ? "  2. Formatting & Rhythm" : "  3. Formatting & Rhythm",
                          statusBadge: !_isFormattingExpanded ? '$_tempo BPM' : null,
                          isExpanded: _isFormattingExpanded,
                          onToggle: () => setState(() => _isFormattingExpanded = !_isFormattingExpanded),
                          child: FormattingSection(
                            selectedRhythmPattern: _selectedRhythmPattern, availableRhythmPatterns: _rhythmPatterns,
                            selectedTimeSignature: _selectedTimeSignature, availableTimeSignatures: _timeSignatures,
                            tempo: _tempo, measuresPerLine: _measuresPerLine, patternMultiplier: _patternMultiplier, currentNps: _currentNps, peakNps: _peakNps,
                            customRhythmController: _customRhythmController, customAccentController: _customAccentController,
                            selectedInstrumentKey: instrumentKey, availableInstruments: _guitarSounds.keys.toList(),
                            breakInterval: _breakInterval, breakLength: _breakLength, endRests: _endRests,
                            onRhythmChanged: (v) { bool w = _isPlaying; setState(() => _selectedRhythmPattern = v!); _generateTab(); if (w) _playLick(); },
                            onTimeSignatureChanged: (v) {
                              final bool w = _isPlaying;
                              final String nextSig = v!;
                              final String prevGrouping = _selectedAccentGrouping;
                              final String nextGrouping = StudioControlRules.resolveAccentGrouping(
                                current: _selectedAccentGrouping,
                                system: _selectedSystem,
                                timeSignature: nextSig,
                              );
                              setState(() {
                                _selectedTimeSignature = nextSig;
                                _selectedAccentGrouping = nextGrouping;
                              });
                              if (prevGrouping != nextGrouping) {
                                _showMessage('Accent Grouping switched to "$nextGrouping" while Time Sig. is $nextSig.');
                              }
                              _generateTab();
                              if (w) _playLick();
                            },
                            onTempoChanged: (v) {
                              setState(() => _tempo = ParamRanges.tempo.clamp(v));
                              // Tempo does not change the notes: keep playing and just scale
                              // the clock. (Re-starting playback on every stepper tick raced.)
                              // The tab text is refreshed once the stepper pauses.
                              _generateTabDebounced(stopPlayback: false, delay: const Duration(milliseconds: 150));
                              if (_isPlaying) _scheduler.speed = _tempo / _playTempo;
                            },
                            onMeasuresChanged: (v) { setState(() => _measuresPerLine = ParamRanges.measuresPerLine.clamp(v)); _generateTab(); },
                            onPatternMultiplierChanged: (v) { setState(() => _patternMultiplier = ParamRanges.patternMultiplier.clamp(v)); _generateTab(); },
                            lickLengthForMultiplier: _lickLength,
                            selectedAccentGrouping: _selectedAccentGrouping,
                            availableAccentGroupings: AccentGrouping.all,
                            disabledAccentGroupings: StudioControlRules.disabledAccentGroupings(
                              system: _selectedSystem,
                              timeSignature: _selectedTimeSignature,
                            ),
                            disabledAccentGroupingReasons: StudioControlRules.disabledAccentGroupingReasons(
                              system: _selectedSystem,
                              timeSignature: _selectedTimeSignature,
                            ),
                            accentGroupingCaption: AccentGrouping.describe(
                              mode: _selectedAccentGrouping,
                              length: _accentTargetLength,
                              timeSignature: _selectedTimeSignature,
                              system: _selectedSystem,
                            ),
                            onAccentGroupingChanged: (v) {
                              if (v == null || v == _selectedAccentGrouping) return;
                              final bool wasPlaying = _isPlaying;
                              setState(() {
                                _selectedAccentGrouping = v;
                                if (v != AccentGrouping.custom && _lastSyncedLickLength == -2) {
                                  _lastSyncedLickLength = 0;
                                }
                              });
                              _generateTab();
                              if (wasPlaying) _playLick();
                            },
                            onCustomRhythmChanged: (_) => _generateTabDebounced(),
                            onCustomAccentChanged: (_) {
                              if (_selectedAccentGrouping != AccentGrouping.custom) {
                                setState(() {
                                  _selectedAccentGrouping = AccentGrouping.custom;
                                  _lastSyncedLickLength = -2;
                                });
                                _showMessage('Accent Grouping switched to Custom to preserve your edited pattern.');
                              }
                              _generateTabDebounced();
                            },
                            customRhythmWarning: _rhythmWarning, customAccentWarning: _accentWarning,
                            onInstrumentChanged: (v) { if (v != null && _guitarSounds.containsKey(v)) _changeGuitarSound(_guitarSounds[v]!); },
                            onBreakIntervalChanged: (v) { setState(() => _breakInterval = ParamRanges.breakInterval.clamp(v)); _generateTab(); },
                            onBreakLengthChanged: (v) { setState(() => _breakLength = ParamRanges.breakLength.clamp(v)); _generateTab(); },
                            onEndRestsChanged: (v) { setState(() => _endRests = ParamRanges.endRests.clamp(v)); _generateTab(); },
                          ),
                        ),
                        Builder(
                          builder: (_) {
                            final NoteTrainerRange? activeRange = _activeStudioTrainerRange;
                            final bool hasSel = _selectionStart != -1 && _selectionEnd != -1;
                            final bool trainingGroup = _hasSelectedGroup &&
                                activeRange != null &&
                                !activeRange.isEmpty;
                            final bool trainingAnchor = hasSel &&
                                !_hasSelectedGroup &&
                                activeRange != null &&
                                !activeRange.isEmpty;
                            final int trainerTotal = (activeRange != null)
                                ? activeRange.totalPlayable
                                : _fullSequenceNoteCount;
                            final int clampedTrainerCount = activeRange != null
                                ? activeRange.clampCount(_trainerNoteCount)
                                : _trainerNoteCount;
                            final int trainerEndIdx =
                                (_isTrainerEnabled && activeRange != null && trainerTotal >= 2)
                                    ? activeRange.endIndexForCount(clampedTrainerCount)
                                    : -1;
                            final int selMin = hasSel ? min(_selectionStart, _selectionEnd) : -1;
                            final int selMax = hasSel ? max(_selectionStart, _selectionEnd) : -1;
                            final String? trainerScopeLabel = trainingGroup
                                ? 'Selected group (Notes ${selMin + 1}–${selMax + 1})'
                                : (trainingAnchor ? 'From Note ${selMin + 1}' : null);
                            final String? trainerFullLabel = trainingGroup
                                ? 'Full Group ($trainerTotal)'
                                : (trainingAnchor ? 'To End ($trainerTotal)' : null);

                            return Column(
                              children: [
                                CollapsibleSection(
                                  title: _selectedSystem == "Manual Entry" ? "  3. Generated Tab" : "  4. Generated Tab",
                                  isExpanded: _isTabExpanded,
                                  onToggle: () => setState(() => _isTabExpanded = !_isTabExpanded),
                                  child: TabOutputSection(
                                    currentSequence: _currentBeats,
                                    generatedTab: _generatedTab,
                                    autoTimeSignature: _autoTimeSignature,
                                    activeNoteNotifier: _activeNoteNotifier,
                                    notesPerMeasure: _notesPerMeasure,
                                    rhythmStr: _activePattern.isNotEmpty ? _activePattern.first : "16th",
                                    measuresPerLine: _measuresPerLine,
                                    selectionStart: _selectionStart,
                                    selectionEnd: _selectionEnd,
                                    trainerEndIndex: trainerEndIdx,
                                    selectedTuning: _selectedTuning,
                                    onBeatTapped: _onBeatTapped,
                                  ),
                                ),
                                if (_selectedSystem != StudioSystems.manual)
                                  CollapsibleSection(
                                    title: "  5. Note-by-Note Trainer",
                                    statusBadge: (_isTrainerEnabled && trainerTotal >= 2)
                                        ? '$clampedTrainerCount/$trainerTotal'
                                        : null,
                                    isExpanded: _isTrainerExpanded,
                                    onToggle: () => setState(() => _isTrainerExpanded = !_isTrainerExpanded),
                                    child: NoteTrainerSection(
                                      isEnabled: _isTrainerEnabled,
                                      noteCount: clampedTrainerCount,
                                      totalNotes: trainerTotal,
                                      lickLength: _lickLength,
                                      scopeLabel: trainerScopeLabel,
                                      fullButtonLabel: trainerFullLabel,
                                      quickSwitchLabel: 'GP Viewer Trainer',
                                      onQuickSwitch: _openGpViewerTrainer,
                                      onToggleEnabled: (enabled) {
                                        final bool wasPlaying = _isPlaying;
                                        setState(() {
                                          _isTrainerEnabled = enabled && trainerTotal >= 2;
                                          if (_isTrainerEnabled && _trainerNoteCount > trainerTotal) {
                                            _trainerNoteCount = 1;
                                          }
                                        });
                                        if (wasPlaying) _playLick();
                                      },
                                      onNoteCountChanged: (count) {
                                        if (count == _trainerNoteCount) return;
                                        final bool wasPlaying = _isPlaying;
                                        setState(() => _trainerNoteCount = count);
                                        if (wasPlaying) _playLick();
                                      },
                                      onSliderChanged: (count) {
                                        if (count == _trainerNoteCount) return;
                                        setState(() => _trainerNoteCount = count);
                                      },
                                      onSliderChangeEnd: (_) {
                                        if (_isPlaying) _playLick();
                                      },
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SavedPresetsScreen(
            savedPresets: _savedPresets, activePreviewId: _previewPresetId,
            initialSortBy: _savedPresetsSortBy, initialSortAscending: _savedPresetsSortAscending,
            onSortChanged: (sortBy, ascending) {
              _savedPresetsSortBy = sortBy;
              _savedPresetsSortAscending = ascending;
              _storage.saveSortPrefs(sortBy, ascending);
            },
            isPreviewPlaying: _isPreviewPlaying, isPreviewLooping: _isPreviewLooping,
            onPlayPreview: (p) {
              final LickPreset healed = _sanitize(p);
              _playLick(
                overrideSequence: _builder.buildSequenceForPreset(healed), overrideTempo: healed.tempo, overrideRhythm: healed.rhythm,
                overrideCustomRhythm: healed.customRhythmString, overrideAccentPattern: healed.customAccentString, overrideTuning: healed.tuning,
                overrideKey: healed.key, overrideScale: healed.scale, overrideInstrument: healed.instrumentIndex, presetId: healed.id,
              );
              // The preview generated its notes in the preset's tuning; put the
              // engine back to the studio's tuning for the fretboard.
              _engine.setTuning(_selectedTuning);
            },
            onStopPreview: _stopPlayback,
            onTogglePreviewLoop: () {
              setState(() => _isPreviewLooping = !_isPreviewLooping);
              if (_isPreviewPlaying) _scheduler.loop = _isPreviewLooping;
            },
            onLoadPreset: _loadPreset,
            onDeletePresets: (ids) async {
              setState(() { _savedPresets.removeWhere((p) => ids.contains(p.id)); if (ids.contains(_previewPresetId)) { _stopPlayback(); _previewPresetId = null; } });
              await _storage.savePresets(_savedPresets);
            },
            onRenamePreset: (id, name) async {
              var i = _savedPresets.indexWhere((p) => p.id == id);
              if (i != -1) {
                setState(() => _savedPresets[i] = _savedPresets[i].copyWith(name: name));
                await _storage.savePresets(_savedPresets);
              }
            },
            storageService: _storage,
            onUpdateTempo: (id, newTempo) {
              if (_isPreviewPlaying && _previewPresetId == id && _playTempo > 0) {
                _scheduler.speed = newTempo / _playTempo;
              }
            },
            onExportPresets: (list) => _storage.exportPresets(list, sharePositionOrigin: _shareOrigin()),
            onExportGp: _exportPresetAsGp,
            onReorderPresets: (o, n) async {
              if (o < 0 || o >= _savedPresets.length) return;
              setState(() {
                final LickPreset moved = _savedPresets.removeAt(o);
                _savedPresets.insert(n.clamp(0, _savedPresets.length), moved);
              });
              await _storage.savePresets(_savedPresets);
            },
            onImport: _importPresets
          ),
          GpxTabScreen(
            openTrainerSignal: _gpTrainerOpenSignal,
            onSwitchToStudioTrainer: _openStudioTrainer,
          ),
        ],
      ),
    );
  }
}
