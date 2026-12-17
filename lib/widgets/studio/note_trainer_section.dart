// [atomic:ui_honesty_stage2_of_4]
// [atomic:stage2_note_trainer_studio]
// [atomic:patch_stage_c]
// [atomic:trainer_selection_stage1]
import 'package:flutter/material.dart';

class NoteTrainerSection extends StatelessWidget {
  final bool isEnabled;
  final int noteCount;
  final int totalNotes;
  final int lickLength;
  final ValueChanged<bool> onToggleEnabled;
  final ValueChanged<int> onNoteCountChanged;
  final ValueChanged<int>? onSliderChanged;
  final ValueChanged<int>? onSliderChangeEnd;

  /// Optional label describing the active scope (e.g. "Selected group (Notes 11–25)").
  final String? scopeLabel;

  /// Unit noun shown in subtitle/buttons ("notes" in Studio, "beats" in GP Viewer).
  final String unitLabel;

  /// Optional override for the final button label (defaults to "Full Tab (N)").
  final String? fullButtonLabel;

  /// Optional shortcut button label + callback to jump between Main Studio and GP Viewer.
  final String? quickSwitchLabel;
  final VoidCallback? onQuickSwitch;

  const NoteTrainerSection({
    super.key,
    required this.isEnabled,
    required this.noteCount,
    required this.totalNotes,
    required this.lickLength,
    required this.onToggleEnabled,
    required this.onNoteCountChanged,
    this.onSliderChanged,
    this.onSliderChangeEnd,
    this.scopeLabel,
    this.unitLabel = 'notes',
    this.fullButtonLabel,
    this.quickSwitchLabel,
    this.onQuickSwitch,
  });

  @override
  Widget build(BuildContext context) {
    final int safeTotal = totalNotes < 1 ? 1 : totalNotes;
    final int safeCount = noteCount.clamp(1, safeTotal);
    final bool canTrain = totalNotes >= 2;
    final int effectiveLick = lickLength > 1 ? lickLength : 1;
    final int currentLick = ((safeCount - 1) ~/ effectiveLick) + 1;
    final int noteInLick = ((safeCount - 1) % effectiveLick) + 1;
    final String lickDetail = (scopeLabel == null && effectiveLick > 1)
        ? ' (Lick $currentLick, note $noteInLick/$effectiveLick)'
        : '';

    final String singularUnit =
        unitLabel.endsWith('s') ? unitLabel.substring(0, unitLabel.length - 1) : unitLabel;
    final String subtitleText;
    if (totalNotes <= 0) {
      subtitleText = scopeLabel != null
          ? 'No playable $unitLabel in $scopeLabel.'
          : 'Generate a scale tab first to start training.';
    } else if (!canTrain) {
      subtitleText = scopeLabel != null
          ? 'Only 1 playable $singularUnit in $scopeLabel — need at least 2 $unitLabel to step through.'
          : 'Only 1 playable $singularUnit — need at least 2 $unitLabel to step through.';
    } else if (isEnabled) {
      subtitleText = scopeLabel != null
          ? '$scopeLabel — playing $safeCount of $safeTotal $unitLabel'
          : 'Playing $safeCount of $safeTotal $unitLabel$lickDetail';
    } else {
      subtitleText = scopeLabel != null
          ? 'Off — $scopeLabel ($safeTotal $unitLabel)'
          : 'Off — playing full generated tab ($safeTotal $unitLabel)';
    }

    final String stepLabel = unitLabel == 'notes' ? 'Notes' : 'Beats';

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            key: const Key('note_trainer_switch'),
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Enable Note-by-Note Trainer',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            subtitle: Text(
              subtitleText,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
            value: isEnabled && canTrain,
            onChanged: canTrain ? onToggleEnabled : null,
          ),
          if (isEnabled && canTrain) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                IconButton(
                  key: const Key('note_trainer_prev_button'),
                  tooltip: 'Previous note (-1)',
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: safeCount > 1 ? () => onNoteCountChanged(safeCount - 1) : null,
                ),
                Expanded(
                  child: Slider(
                    key: const Key('note_trainer_slider'),
                    value: safeCount.toDouble(),
                    min: 1,
                    max: safeTotal.toDouble(),
                    divisions: safeTotal - 1,
                    label: '$safeCount / $safeTotal',
                    onChanged: (v) {
                      final int next = v.round();
                      if (next == safeCount) return;
                      if (onSliderChanged != null) {
                        onSliderChanged!(next);
                      } else {
                        onNoteCountChanged(next);
                      }
                    },
                    onChangeEnd: onSliderChangeEnd != null
                        ? (v) => onSliderChangeEnd!(v.round())
                        : null,
                  ),
                ),
                IconButton(
                  key: const Key('note_trainer_next_button'),
                  tooltip: 'Next note (+1)',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: safeCount < safeTotal ? () => onNoteCountChanged(safeCount + 1) : null,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: safeCount > 1 ? () => onNoteCountChanged(1) : null,
                  child: const Text('Reset (1)'),
                ),
                if (effectiveLick > 1 && effectiveLick < safeTotal)
                  OutlinedButton(
                    onPressed: safeCount != effectiveLick
                        ? () => onNoteCountChanged(effectiveLick)
                        : null,
                    child: Text(unitLabel == 'notes' ? '1 Lick ($effectiveLick)' : '1 Bar ($effectiveLick)'),
                  ),
                if (effectiveLick > 1 && effectiveLick < safeTotal)
                  OutlinedButton(
                    onPressed: safeCount < safeTotal
                        ? () => onNoteCountChanged((safeCount + effectiveLick).clamp(1, safeTotal))
                        : null,
                    child: Text('+$effectiveLick $stepLabel'),
                  ),
                OutlinedButton(
                  onPressed: safeCount < safeTotal ? () => onNoteCountChanged(safeTotal) : null,
                  child: Text(fullButtonLabel ?? 'Full Tab ($safeTotal)'),
                ),
              ],
            ),
          ],
          if (onQuickSwitch != null && quickSwitchLabel != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('note_trainer_quick_switch_button'),
                onPressed: onQuickSwitch,
                icon: const Icon(Icons.swap_horiz, size: 16),
                label: Text(quickSwitchLabel!, style: const TextStyle(fontSize: 12)),
              ),
            ),
        ],
      ),
    );
  }
}
