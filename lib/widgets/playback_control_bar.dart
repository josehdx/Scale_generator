// [atomic:ui_honesty_stage2_of_4]
// [atomic:patch_stage_c]
import 'package:flutter/material.dart';
import '../models/gp_track.dart';
import '../models/param_ranges.dart';
import '../utils/studio_control_rules.dart';

/// A reusable playback toolbar used by both the main Tab Studio and the GP Viewer.
class PlaybackControlBar extends StatelessWidget {
  final bool isPlaying;
  final bool isMidiReady;
  final bool isLooping;
  final bool hasSequence;
  final bool hasSelection;
  final int selectionStart;
  final int selectionEnd;
  final VoidCallback onPlay;
  final VoidCallback onStop;
  final VoidCallback onToggleLoop;
  final VoidCallback onSave;
  final VoidCallback onCopy;
  final VoidCallback onClearSelection;

  /// Called when the red cross is tapped with no active selection to reset
  /// any remaining loop-gap rests.
  final VoidCallback? onClearRests;
  final bool hasRests;

  // --- GP Viewer extensions (optional, backward-compatible) ---
  final bool isPaused;
  final LoopMode? gpLoopMode;
  final VoidCallback? onCycleLoopMode;
  final VoidCallback? onRewind;
  final double? speedMultiplier;
  final ValueChanged<double>? onSpeedChanged;
  final int? endRests;
  final ValueChanged<int>? onEndRestsChanged;

  // --- UI honesty extensions (optional, backward-compatible) ---
  /// Active Note-by-Note Trainer count/total shown as a visible status pill so
  /// collapsed trainer sections never limit playback silently.
  final int? trainerActiveCount;
  final int? trainerTotalCount;
  final String trainerUnitLabel;
  final VoidCallback? onTrainerBadgeTapped;

  /// True in Manual Entry where a single selected beat doubles as the cursor.
  final bool singleSelectionIsCursor;

  /// Whether GP Viewer can enter `LoopMode.selection` on the next loop tap.
  final bool canLoopSelection;

  const PlaybackControlBar({
    super.key,
    required this.isPlaying,
    required this.isMidiReady,
    required this.isLooping,
    required this.hasSequence,
    required this.hasSelection,
    required this.selectionStart,
    required this.selectionEnd,
    required this.onPlay,
    required this.onStop,
    required this.onToggleLoop,
    required this.onSave,
    required this.onCopy,
    required this.onClearSelection,
    this.onClearRests,
    this.hasRests = false,
    this.isPaused = false,
    this.gpLoopMode,
    this.onCycleLoopMode,
    this.onRewind,
    this.speedMultiplier,
    this.onSpeedChanged,
    this.endRests,
    this.onEndRestsChanged,
    this.trainerActiveCount,
    this.trainerTotalCount,
    this.trainerUnitLabel = 'notes',
    this.onTrainerBadgeTapped,
    this.singleSelectionIsCursor = false,
    this.canLoopSelection = true,
  });

  void _explainDisabledTap(BuildContext context, String reason) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(reason),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  IconData _loopIcon(LoopMode mode) {
    switch (mode) {
      case LoopMode.off:
        return Icons.repeat;
      case LoopMode.all:
        return Icons.repeat_on;
      case LoopMode.selection:
        return Icons.repeat_one_on;
    }
  }

  Color _loopColor(LoopMode mode) {
    switch (mode) {
      case LoopMode.off:
        return Colors.grey;
      case LoopMode.all:
        return Colors.amberAccent;
      case LoopMode.selection:
        return Colors.cyanAccent;
    }
  }

  String _loopTooltip(LoopMode mode) {
    switch (mode) {
      case LoopMode.off:
        return 'Loop off (tap: loop the whole song)';
      case LoopMode.all:
        return canLoopSelection
            ? 'Looping the whole song (tap: loop the selection)'
            : 'Looping the whole song (tap: loop off)';
      case LoopMode.selection:
        return 'Looping the selection (tap: loop off)';
    }
  }

  Widget _buildLoopGapControl() {
    final int currentRests = endRests ?? 0;
    return Tooltip(
      message: 'Silent 16th-note rests added after the selection / song, '
          'so loops have a gap before they repeat',
      child: Container(
        key: const Key('playback_loop_gap_pill'),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.grey.shade800,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Text('Loop gap:', style: TextStyle(fontSize: 11, color: Colors.grey)),
            ),
            IconButton(
              key: const Key('playback_fewer_rests_button'),
              tooltip: 'Fewer rests',
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              padding: EdgeInsets.zero,
              icon: Icon(
                Icons.remove_circle_outline,
                size: 20,
                color: currentRests > 0 ? Colors.white70 : Colors.white24,
              ),
              onPressed: currentRests > 0
                  ? () => onEndRestsChanged!(currentRests - 1)
                  : null,
            ),
            Text(
              '$currentRests',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.amberAccent,
              ),
            ),
            IconButton(
              key: const Key('playback_more_rests_button'),
              tooltip: 'More rests',
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              padding: EdgeInsets.zero,
              icon: Icon(
                Icons.add_circle_outline,
                size: 20,
                color: currentRests < ParamRanges.endRests.max
                    ? Colors.white70
                    : Colors.white24,
              ),
              onPressed: currentRests < ParamRanges.endRests.max
                  ? () => onEndRestsChanged!(currentRests + 1)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  void _showSpeedDialog(BuildContext context) {
    if (onSpeedChanged == null || !hasSequence) return;
    double current = speedMultiplier ?? 1.0;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF222222),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Playback Speed',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        GestureDetector(
                          onTap: () async {
                            final double? nextSpeed = await showDialog<double>(
                              context: context,
                              builder: (_) => _SpeedInputDialog(initialSpeed: current),
                            );
                            if (nextSpeed != null && context.mounted) {
                              setModalState(() => current = nextSpeed);
                              onSpeedChanged!(nextSpeed);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade800,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${current.toStringAsFixed(2)}x',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.blueAccent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline, color: Colors.white70),
                          onPressed: current > 0.10
                              ? () {
                                  final next = ((current - 0.01) * 100).round() / 100.0;
                                  final clamped = next.clamp(0.1, 2.0);
                                  setModalState(() => current = clamped);
                                  onSpeedChanged!(clamped);
                                }
                              : null,
                        ),
                        Expanded(
                          child: Slider(
                            value: current.clamp(0.1, 2.0),
                            min: 0.1,
                            max: 2.0,
                            divisions: 190,
                            label: '${current.toStringAsFixed(2)}x',
                            activeColor: Colors.blueAccent,
                            inactiveColor: Colors.grey.shade800,
                            onChanged: (val) {
                              final snapped = ((val * 100).round() / 100.0).clamp(0.1, 2.0);
                              setModalState(() => current = snapped);
                              onSpeedChanged!(snapped);
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline, color: Colors.white70),
                          onPressed: current < 2.00
                              ? () {
                                  final next = ((current + 0.01) * 100).round() / 100.0;
                                  final clamped = next.clamp(0.1, 2.0);
                                  setModalState(() => current = clamped);
                                  onSpeedChanged!(clamped);
                                }
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((preset) {
                        final bool isSelected = (current - preset).abs() < 0.005;
                        return ChoiceChip(
                          label: Text(
                            '${preset}x',
                            style: TextStyle(
                              fontSize: 12,
                              color: isSelected ? Colors.white : Colors.grey.shade300,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: Colors.blueAccent,
                          backgroundColor: Colors.grey.shade800,
                          onSelected: (_) {
                            setModalState(() => current = preset);
                            onSpeedChanged!(preset);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool gpMode = gpLoopMode != null;
    final bool showTrainerBadge = trainerActiveCount != null &&
        trainerTotalCount != null &&
        trainerTotalCount! > 0;
    final bool hasActiveRests = hasRests || (endRests ?? 0) > 0;

    String playLabel;
    if (hasSelection) {
      if (selectionStart == selectionEnd) {
        playLabel = 'Play from here';
      } else {
        playLabel = 'Play selected group';
      }
    } else {
      playLabel = 'Play';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (onRewind != null) ...[
                  Tooltip(
                    message: 'Rewind to the beginning',
                    child: InkWell(
                      onTap: hasSequence ? onRewind : null,
                      onDoubleTap: hasSequence ? onClearSelection : null,
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                        child: Icon(
                          Icons.first_page,
                          color: hasSequence ? Colors.white : Colors.white24,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],

                if (isPlaying)
                  ElevatedButton.icon(
                    onPressed: gpMode ? onPlay : onStop,
                    icon: Icon(gpMode ? Icons.pause : Icons.stop),
                    label: Text(gpMode ? 'Pause' : 'Stop'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                    ),
                  )
                else if (gpMode && isPaused)
                  ElevatedButton.icon(
                    onPressed: (isMidiReady && hasSequence) ? onPlay : null,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Resume'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orangeAccent,
                      foregroundColor: Colors.white,
                    ),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: (isMidiReady && hasSequence) ? onPlay : null,
                    icon: const Icon(Icons.play_arrow),
                    label: Text(playLabel),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                const SizedBox(width: 4),

                if (gpMode)
                  IconButton(
                    icon: const Icon(Icons.stop_circle_outlined),
                    color: Colors.redAccent,
                    disabledColor: Colors.white24,
                    tooltip: 'Stop & Reset',
                    onPressed: hasSequence ? onStop : null,
                  ),
                const SizedBox(width: 4),

                if (gpMode)
                  IconButton(
                    icon: Icon(
                      _loopIcon(gpLoopMode!),
                      color: hasSequence ? _loopColor(gpLoopMode!) : Colors.white24,
                    ),
                    tooltip: _loopTooltip(gpLoopMode!),
                    onPressed: hasSequence ? (onCycleLoopMode ?? onToggleLoop) : null,
                  )
                else
                  IconButton(
                    icon: Icon(
                      isLooping ? Icons.repeat_on : Icons.repeat,
                      color: isLooping ? Colors.amberAccent : Colors.grey,
                    ),
                    tooltip: isLooping ? 'Looping ON' : 'Looping OFF',
                    onPressed: onToggleLoop,
                  ),

                if (speedMultiplier != null) ...[
                  const SizedBox(width: 4),
                  Opacity(
                    opacity: hasSequence ? 1.0 : 0.45,
                    child: InkWell(
                      onTap: hasSequence ? () => _showSpeedDialog(context) : null,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade800,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: (speedMultiplier != 1.0)
                                ? Colors.blueAccent
                                : Colors.grey.shade700,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.speed, size: 14, color: Colors.blueAccent),
                            const SizedBox(width: 4),
                            Text(
                              '${(speedMultiplier ?? 1.0).toStringAsFixed(2)}x',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: (speedMultiplier != 1.0)
                                    ? Colors.blueAccent
                                    : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],

                if (!gpMode) ...[
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: !hasSequence
                        ? () => _explainDisabledTap(
                              context,
                              StudioControlRules.emptySequenceActionReason,
                            )
                        : null,
                    child: IconButton(
                      key: const Key('playback_save_preset_button'),
                      icon: const Icon(Icons.bookmark_add),
                      tooltip: hasSequence ? 'Save Preset' : 'Generate notes first to save',
                      onPressed: hasSequence ? onSave : null,
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: !hasSequence
                        ? () => _explainDisabledTap(
                              context,
                              StudioControlRules.emptySequenceActionReason,
                            )
                        : null,
                    child: IconButton(
                      key: const Key('playback_copy_output_button'),
                      icon: const Icon(Icons.copy),
                      tooltip: hasSequence ? 'Copy Output' : 'Generate notes first to copy',
                      onPressed: hasSequence ? onCopy : null,
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (showTrainerBadge)
            Padding(
              padding: const EdgeInsets.only(top: 3.0),
              child: InkWell(
                key: const Key('playback_trainer_status_badge'),
                onTap: onTrainerBadgeTapped,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade900.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.school, size: 12, color: Colors.tealAccent),
                      const SizedBox(width: 4),
                      Text(
                        'Trainer: $trainerActiveCount / $trainerTotalCount $trainerUnitLabel',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.tealAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          if (gpMode && gpLoopMode != LoopMode.off)
            Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Text(
                gpLoopMode == LoopMode.all ? '  Loop All' : '  Loop Selection',
                style: TextStyle(
                  fontSize: 10,
                  color: _loopColor(gpLoopMode!),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

          if (hasSelection)
            Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    selectionStart == selectionEnd
                        ? (singleSelectionIsCursor
                            ? 'Cursor at Note ${selectionStart + 1}'
                            : 'Note ${selectionStart + 1} selected')
                        : 'Notes ${selectionStart + 1} - ${selectionEnd + 1}',
                    style: const TextStyle(fontSize: 11, color: Colors.cyanAccent),
                  ),
                  if (onEndRestsChanged != null) _buildLoopGapControl(),
                  IconButton(
                    tooltip: 'Clear selection',
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.cancel, size: 22, color: Colors.redAccent),
                    onPressed: onClearSelection,
                  ),
                ],
              ),
            ),

          if (!hasSelection && hasActiveRests)
            Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  if (onEndRestsChanged != null && (endRests ?? 0) > 0)
                    _buildLoopGapControl(),
                  if (onClearRests != null)
                    Tooltip(
                      message: 'Clear resting sections',
                      child: IconButton(
                        key: const Key('playback_clear_rests_button'),
                        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.cancel, size: 22, color: Colors.redAccent),
                        onPressed: onClearRests,
                      ),
                    ),
                ],
              ),
            ),

          if (hasSelection && selectionStart == selectionEnd)
            Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Text(
                singleSelectionIsCursor
                    ? 'Fret taps insert after cursor — tap another note to select a range'
                    : 'Tap another note to select a range',
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }
}

class _SpeedInputDialog extends StatefulWidget {
  final double initialSpeed;
  const _SpeedInputDialog({required this.initialSpeed});

  @override
  State<_SpeedInputDialog> createState() => _SpeedInputDialogState();
}

class _SpeedInputDialogState extends State<_SpeedInputDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initialSpeed.toStringAsFixed(2));

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final double? parsed = double.tryParse(_ctrl.text.trim());
    if (parsed == null) {
      Navigator.of(context).pop();
      return;
    }
    final double clamped = ((parsed * 100).round() / 100.0).clamp(0.1, 2.0);
    Navigator.of(context).pop(clamped);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.grey.shade900,
      title: const Text('Set Speed (0.10 - 2.00)', style: TextStyle(color: Colors.white, fontSize: 16)),
      content: TextField(
        controller: _ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(color: Colors.white),
        decoration: const InputDecoration(
          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.blueAccent)),
        ),
        autofocus: true,
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Set'),
        ),
      ],
    );
  }
}
