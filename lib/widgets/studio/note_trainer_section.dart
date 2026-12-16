// [atomic:patch_stage_c]
// [atomic:stage2_note_trainer_studio]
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
  });

  @override
  Widget build(BuildContext context) {
    final int safeTotal = totalNotes < 1 ? 1 : totalNotes;
    final int safeCount = noteCount.clamp(1, safeTotal);
    final bool hasNotes = totalNotes > 0;
    final int effectiveLick = lickLength > 1 ? lickLength : 1;
    final int currentLick = ((safeCount - 1) ~/ effectiveLick) + 1;
    final int noteInLick = ((safeCount - 1) % effectiveLick) + 1;
    final String lickDetail = effectiveLick > 1
        ? ' (Lick $currentLick, note $noteInLick/$effectiveLick)'
        : '';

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
              !hasNotes
                  ? 'Generate a scale tab first to start training.'
                  : (isEnabled
                      ? 'Playing $safeCount of $safeTotal notes$lickDetail'
                      : 'Off — playing full generated tab ($safeTotal notes)'),
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
            value: isEnabled && hasNotes,
            onChanged: hasNotes ? onToggleEnabled : null,
          ),
          if (isEnabled && hasNotes) ...[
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
                    max: safeTotal > 1 ? safeTotal.toDouble() : 2.0,
                    divisions: safeTotal > 1 ? safeTotal - 1 : null,
                    label: '$safeCount / $safeTotal',
                    onChanged: safeTotal > 1
                        ? (v) {
                            final int next = v.round();
                            if (next == safeCount) return;
                            if (onSliderChanged != null) {
                              onSliderChanged!(next);
                            } else {
                              onNoteCountChanged(next);
                            }
                          }
                        : null,
                    onChangeEnd: (safeTotal > 1 && onSliderChangeEnd != null)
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
                    child: Text('1 Lick ($effectiveLick)'),
                  ),
                if (effectiveLick > 1 && effectiveLick < safeTotal)
                  OutlinedButton(
                    onPressed: safeCount < safeTotal
                        ? () => onNoteCountChanged((safeCount + effectiveLick).clamp(1, safeTotal))
                        : null,
                    child: Text('+$effectiveLick Notes'),
                  ),
                OutlinedButton(
                  onPressed: safeCount < safeTotal ? () => onNoteCountChanged(safeTotal) : null,
                  child: Text('Full Tab ($safeTotal)'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
