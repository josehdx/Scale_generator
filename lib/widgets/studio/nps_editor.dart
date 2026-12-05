import 'package:flutter/material.dart';
import '../../utils/nps_profile.dart';

/// Six small steppers, one per string, in the same order as the stored text:
/// string 1 (high e) on the left ... string 6 (low E) on the right.
///
/// No keyboard is needed, so this editor can never be covered by the on-screen
/// keyboard, and the text can never be invalid (the old free-text field could).
class NpsEditor extends StatelessWidget {
  final NpsProfile profile;

  /// Receives the new profile as text, e.g. "3,4,3,4,3,3".
  final ValueChanged<String> onChanged;

  const NpsEditor({super.key, required this.profile, required this.onChanged});

  void _set(int index, int value) {
    final List<int> next = List<int>.of(profile.counts);
    next[index] = value;
    onChanged(next.join(','));
  }

  Widget _stepButton({required IconData icon, required String tooltip, required VoidCallback? onPressed}) {
    return IconButton(
      icon: Icon(icon, size: 24),
      tooltip: tooltip,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 38),
    );
  }

  @override
  Widget build(BuildContext context) {
    const TextStyle dim = TextStyle(fontSize: 10, color: Colors.grey);
    final int total = profile.total;

    return Semantics(
      container: true,
      label: 'Notes per string, string 1 to 6: ${profile.summary}',
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0x1A2196F3),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0x4D448AFF)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('1st string (high e)', style: dim),
                  Icon(Icons.arrow_forward, size: 12, color: Colors.grey),
                  Text('6th string (low E)', style: dim),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < NpsProfile.stringCount; i++)
                  Expanded(
                    child: Builder(builder: (BuildContext context) {
                      final int count = profile.counts[i];
                      final String name = NpsProfile.stringNames[i];
                      final bool canUp = count < NpsProfile.maxPerString;
                      // The last note of the whole profile cannot be removed.
                      final bool canDown = count > 0 && total > 1;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${i + 1}', style: dim),
                          Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          _stepButton(
                            icon: Icons.keyboard_arrow_up,
                            tooltip: 'More notes on string ${i + 1} ($name)',
                            onPressed: canUp ? () => _set(i, count + 1) : null,
                          ),
                          Text(
                            '$count',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.lightBlueAccent),
                          ),
                          _stepButton(
                            icon: Icons.keyboard_arrow_down,
                            tooltip: 'Fewer notes on string ${i + 1} ($name)',
                            onPressed: canDown ? () => _set(i, count - 1) : null,
                          ),
                        ],
                      );
                    }),
                  ),
              ],
            ),
            Text('$total notes, played from the 6th string up', style: dim),
          ],
        ),
      ),
    );
  }
}
