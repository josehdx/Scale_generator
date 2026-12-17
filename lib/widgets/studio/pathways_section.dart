// [atomic:ui_honesty_stage4_of_5]
// [atomic:stage1_context_disabled_controls]
import 'package:flutter/material.dart';
import '../../models/motif_token.dart';
import '../../models/studio_systems.dart';
import 'studio_components.dart';

class PathwaysSection extends StatelessWidget {
  final String selectedPathway;
  final List<String> availablePathways;
  final String selectedDirection;
  final List<String> availableDirections;
  final String selectedSystem;
  final List<MotifToken> motifTokens;
  final TextEditingController customSequenceController;

  /// Which of the typed indices the generator will skip (null = all used).
  final String? customSequenceWarning;

  /// How many Low / High notes really exist (most notes on any string in the
  /// range); null = use the old per-system guess.
  final int? motifPaletteSize;

  /// Which motif notes repeat a string's last note because the string is short.
  final String? motifWarning;

  /// Contextually greyed-out options in Pathway and Loop Direction dropdowns.
  final Set<String> disabledPathways;
  final Map<String, String> disabledPathwayReasons;
  final Set<String> disabledDirections;
  final Map<String, String> disabledDirectionReasons;
  final String? disabledHint;

  final ValueChanged<String?> onPathwayChanged;
  final ValueChanged<String?> onDirectionChanged;
  final ValueChanged<String> onMotifAdded;
  final Function(int) onMotifRemoved;
  final Function(int, int) onMotifReordered;
  final VoidCallback onClearMotifs;
  final ValueChanged<String> onCustomSequenceChanged;

  const PathwaysSection({
    super.key,
    required this.selectedPathway,
    required this.availablePathways,
    required this.selectedDirection,
    required this.availableDirections,
    required this.selectedSystem,
    required this.motifTokens,
    required this.customSequenceController,
    required this.onPathwayChanged,
    required this.onDirectionChanged,
    required this.onMotifAdded,
    required this.onMotifRemoved,
    required this.onMotifReordered,
    required this.onClearMotifs,
    required this.onCustomSequenceChanged,
    this.customSequenceWarning,
    this.motifPaletteSize,
    this.motifWarning,
    this.disabledPathways = const <String>{},
    this.disabledPathwayReasons = const <String, String>{},
    this.disabledDirections = const <String>{},
    this.disabledDirectionReasons = const <String, String>{},
    this.disabledHint,
  });

  /// "L2" -> "Low 2", "H1" -> "High 1". The stored token stays "L2" (the engine
  /// and saved presets use it); only the label changes.
  static String prettyToken(String v) {
    if (v.length >= 2 && (v[0] == 'L' || v[0] == 'H') && int.tryParse(v.substring(1)) != null) {
      return '${v[0] == 'L' ? 'Low' : 'High'} ${v.substring(1)}';
    }
    return v;
  }

  Widget _buildMotifChipBuilder() {
    // The palette offers only notes that exist. The old fixed guesses (6 for 3NPS
    // although a string has 3 notes, 8 for custom NPS) offered notes that were
    // silently replaced by the last note of the string.
    int maxNotes = 4;
    if (selectedSystem == StudioSystems.threeNps) {
      maxNotes = 3;
    } else if (StudioSystems.migrate(selectedSystem) == StudioSystems.fretWindow) {
      maxNotes = 4;
    } else if (selectedSystem == StudioSystems.customNps) {
      maxNotes = 8;
    } else if (selectedSystem == StudioSystems.singleString) {
      maxNotes = 8;
    }
    if (motifPaletteSize != null) maxNotes = motifPaletteSize!.clamp(1, 16);
    
    List<String> availableNotes = [];
    if (selectedSystem == "Single String Horizontal") {
      for (int i = 1; i <= maxNotes; i++) {
        availableNotes.add("$i");
      }
    } else {
      for (int i = 1; i <= maxNotes; i++) {
        availableNotes.add("L$i");
      }
      for (int i = 1; i <= maxNotes; i++) {
        availableNotes.add("H$i");
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 12.0, bottom: 4.0),
          child: Text("Motif timeline", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 6.0),
          child: Text(
            "Press and hold a note, then drag it to reorder. Tap x to remove.",
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ),
        Container(
          height: 60,
          decoration: BoxDecoration(
            color: Colors.black45,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade800),
          ),
          child: motifTokens.isEmpty
              ? const Center(child: Text("Sequence empty. Add notes from below.", style: TextStyle(color: Colors.grey, fontSize: 12)))
              : ReorderableListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
                  itemCount: motifTokens.length,
                  itemBuilder: (context, index) {
                    final token = motifTokens[index];
                    bool isLower = token.value.startsWith('L');
                    bool isSingle = int.tryParse(token.value) != null;
                    Color chipColor = isSingle 
                        ? Colors.indigo.shade800 
                        : (isLower ? Colors.blue.shade900 : Colors.teal.shade900);

                    return Padding(
                      key: ValueKey(token.id),
                      padding: const EdgeInsets.only(right: 8.0),
                      child: InputChip(
                        label: Text(prettyToken(token.value), style: const TextStyle(fontWeight: FontWeight.bold)),
                        backgroundColor: chipColor,
                        deleteButtonTooltipMessage: 'Remove',
                        deleteIcon: const Icon(Icons.cancel, size: 20, color: Colors.white70),
                        onDeleted: () => onMotifRemoved(index),
                      ),
                    );
                  },
                  onReorderItem: onMotifReordered,
                ),
        ),
        if (motifWarning != null)
          Padding(
            padding: const EdgeInsets.only(top: 6.0),
            child: Text(motifWarning!, style: const TextStyle(fontSize: 12, color: Colors.amberAccent)),
          ),
        const Padding(
          padding: EdgeInsets.only(top: 12.0, bottom: 4.0),
          child: Text("Notes to add (tap)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 6.0),
          child: Text(
            selectedSystem == "Single String Horizontal"
                ? "The number is the position of the note along the string (1 = lowest fret)."
                : "Strings are taken in pairs. Low = a note on the lower-pitched string of the pair, "
                    "High = a note on the higher-pitched one. The number is which note of that string "
                    "(1 = lowest fret in the position).",
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: availableNotes.map((note) {
            bool isLower = note.startsWith('L');
            bool isSingle = int.tryParse(note) != null;
            Color borderColor = isSingle 
                ? Colors.indigo.shade700 
                : (isLower ? Colors.blue.shade700 : Colors.teal.shade700);

            return ActionChip(
              label: Text(prettyToken(note)),
              backgroundColor: Colors.grey.shade900,
              side: BorderSide(color: borderColor),
              onPressed: () => onMotifAdded(note),
            );
          }).toList(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: motifTokens.isNotEmpty ? onClearMotifs : null,
            icon: const Icon(Icons.delete_sweep, size: 16, color: Colors.redAccent),
            label: const Text("Clear Sequence", style: TextStyle(color: Colors.redAccent)),
          ),
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: StudioDropdown(
                key: const Key('pathway_dropdown'),
                label: 'Pathway',
                value: selectedPathway,
                items: availablePathways,
                disabledItems: disabledPathways,
                disabledItemReasons: disabledPathwayReasons,
                onChanged: onPathwayChanged,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: StudioDropdown(
                key: const Key('direction_dropdown'),
                label: 'Loop Direction',
                value: selectedDirection,
                items: availableDirections,
                disabledItems: disabledDirections,
                disabledItemReasons: disabledDirectionReasons,
                onChanged: onDirectionChanged,
              ),
            ),
          ],
        ),
        if (disabledHint != null && disabledHint!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4.0, left: 2.0, right: 2.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(disabledHint!, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ),
          ),
        if (selectedPathway == "Custom Motif Builder")
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: _buildMotifChipBuilder(),
          )
        else if (selectedPathway == "Custom Sequence (Indices)")
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: StudioTextField(
              label: "Note Sequence (1-based index)",
              hintText: "e.g., 1, 2, 3, 2, 3, 4",
              controller: customSequenceController,
              onChanged: onCustomSequenceChanged,
              numberList: true,
              warningText: customSequenceWarning,
            ),
          ),
      ],
    );
  }
}