// [atomic:ui_honesty_stage4_of_5]
// [atomic:policy_exclusions_stage2]
// [atomic:stage3_grouped_scale_picker]
// [atomic:stage1_context_disabled_controls]
// [atomic:dynamic_fret_label]
import 'package:flutter/material.dart';
import '../../models/param_ranges.dart';
import '../../models/studio_systems.dart';
import '../../utils/nps_profile.dart';
import 'nps_editor.dart';
import 'scale_picker_field.dart';
import 'studio_components.dart';

class TheorySection extends StatelessWidget {
  final bool isManualMode;
  final String manualSelectedDuration;
  final String selectedKey;
  final List<String> availableKeys;
  final String selectedScale;
  final List<String> availableScales;
  final String selectedTuning;
  final List<String> availableTunings;
  final String selectedSystem;
  final List<String> availableSystems;
  final int singleStringTarget;
  final int startString;
  final int endString;
  final int startFret;
  final bool isDescending;
  final bool keyEnabled;
  final String? keyDisabledReason;
  final Set<String> disabledSystems;
  final Map<String, String> disabledSystemReasons;
  final Set<String> disabledScales;
  final String? disabledScaleReason;
  final bool hasManualNotes;
  final Set<int> activeStrings;
  
  /// Parsed NPS text (counts + error) and the run's fit warnings. The strings
  /// are numbered 1 (high e) to 6 (low E), the same order as the text.
  final NpsProfile npsParsed;
  final List<String> npsWarnings;

  final VoidCallback onCursorLeft;
  final VoidCallback onCursorRight;
  final VoidCallback onInsertRest;
  final VoidCallback onDeleteMenu;
  final ValueChanged<String?> onManualDurationChanged;
  
  final ValueChanged<String?> onKeyChanged;
  final ValueChanged<String?> onScaleChanged;
  final ValueChanged<String?> onTuningChanged;
  final ValueChanged<String?> onSystemChanged;
  final ValueChanged<String?> onSingleStringTargetChanged;
  final ValueChanged<String?> onStartStringChanged;
  final ValueChanged<String?> onEndStringChanged;
  final VoidCallback onSwapStrings;
  final ValueChanged<String> onCustomNpsChanged;
  final ValueChanged<int> onStartFretChanged;

  const TheorySection({
    super.key,
    required this.isManualMode,
    required this.manualSelectedDuration,
    required this.selectedKey,
    required this.availableKeys,
    required this.selectedScale,
    required this.availableScales,
    required this.selectedTuning,
    required this.availableTunings,
    required this.selectedSystem,
    required this.availableSystems,
    required this.singleStringTarget,
    required this.startString,
    required this.endString,
    required this.startFret,
    this.isDescending = false,
    this.keyEnabled = true,
    this.keyDisabledReason,
    this.disabledSystems = const <String>{},
    this.disabledSystemReasons = const <String, String>{},
    this.disabledScales = const <String>{},
    this.disabledScaleReason,
    this.hasManualNotes = true,
    this.activeStrings = const <int>{1, 2, 3, 4, 5, 6},
    required this.npsParsed,
    required this.npsWarnings,
    required this.onCursorLeft,
    required this.onCursorRight,
    required this.onInsertRest,
    required this.onDeleteMenu,
    required this.onManualDurationChanged,
    required this.onKeyChanged,
    required this.onScaleChanged,
    required this.onTuningChanged,
    required this.onSystemChanged,
    required this.onSingleStringTargetChanged,
    required this.onStartStringChanged,
    required this.onEndStringChanged,
    required this.onSwapStrings,
    required this.onCustomNpsChanged,
    required this.onStartFretChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (!isManualMode)
          Row(
            children: [
              Expanded(
                flex: 3,
                child: StudioDropdown( disabledReason: keyDisabledReason,  key: const Key('theory_key_dropdown'), enabled: keyEnabled, 
                  label: 'Key',
                  value: selectedKey,
                  items: availableKeys,
                  onChanged: onKeyChanged,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 5,
                child: ScalePickerField(
                key: const Key('scale_picker_field'),
                value: selectedScale,
                availableScales: availableScales,
                disabledScales: disabledScales,
                disabledScaleReason: disabledScaleReason,
                onChanged: onScaleChanged,
              ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 4,
                child: StudioDropdown(
                  label: 'Tuning',
                  value: selectedTuning,
                  items: availableTunings,
                  onChanged: onTuningChanged,
                ),
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(
                flex: 4,
                child: StudioDropdown(
                  label: 'Tuning (Dictates Audio Pitch)',
                  value: selectedTuning,
                  items: availableTunings,
                  onChanged: onTuningChanged,
                ),
              ),
            ],
          ),
        
        const SizedBox(height: 8),
        
        Row(
          children: [
            Expanded(
              flex: 2,
              child: StudioDropdown( disabledItemReasons: disabledSystemReasons,  key: const Key('theory_system_dropdown'), disabledItems: disabledSystems, 
                label: 'System',
                value: selectedSystem,
                items: availableSystems,
                onChanged: onSystemChanged,
              ),
            ),
            const SizedBox(width: 8),
            if (selectedSystem == "Single String Horizontal")
              Expanded(
                flex: 2,
                child: StudioDropdown(
                  label: 'String Target',
                  value: singleStringTarget.toString(),
                  items: const ["1", "2", "3", "4", "5", "6"],
                  onChanged: onSingleStringTargetChanged,
                ),
              )
            else if (!isManualMode) ...[
              Expanded(
                child: StudioDropdown(
                  label: 'Start Str',
                  value: startString.toString(),
                  items: const ["1", "2", "3", "4", "5", "6"],
                  onChanged: onStartStringChanged,
                ),
              ),
              GestureDetector(
                key: const Key('theory_swap_strings_tap_guard'),
                behavior: HitTestBehavior.opaque,
                onTap: startString == endString
                    ? () {
                        final messenger = ScaffoldMessenger.maybeOf(context);
                        messenger?.hideCurrentSnackBar();
                        messenger?.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Start and End string are both $startString — pick two different strings to swap.',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    : null,
                child: IconButton(
                  key: const Key('theory_swap_strings_button'),
                  icon: Icon(
                    Icons.swap_horiz,
                    color: startString != endString ? Colors.grey : Colors.white24,
                  ),
                  tooltip: startString != endString
                      ? 'Swap start and end string'
                      : 'Select two different strings to swap',
                  onPressed: startString != endString ? onSwapStrings : null,
                ),
              ),
              Expanded(
                child: StudioDropdown(
                  label: 'End Str',
                  value: endString.toString(),
                  items: const ["1", "2", "3", "4", "5", "6"],
                  onChanged: onEndStringChanged,
                ),
              ),
            ],
          ],
        ),
        if (!isManualMode && selectedSystem != StudioSystems.singleString && startString != endString)
          Padding(
            padding: const EdgeInsets.only(top: 4.0, left: 2.0, right: 2.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Run: string $startString to string $endString (${startString > endString ? 'low to high pitch' : 'high to low pitch'}). '
                'Loop Direction follows the string order.',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
          )
        else if (!isManualMode && selectedSystem != StudioSystems.singleString && startString == endString)
          Padding(
            padding: const EdgeInsets.only(top: 4.0, left: 2.0, right: 2.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Single string selected (string $startString only). Pick two different strings to enable 2-string motifs or descending sweeps.',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
          ),
        if (!isManualMode && selectedSystem == StudioSystems.customNps && activeStrings.length < 6)
          Padding(
            padding: const EdgeInsets.only(top: 4.0, left: 2.0, right: 2.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Active range uses strings ${(activeStrings.toList()..sort()).join(', ')} only — other NPS string counts are ignored.',
                key: const Key('custom_nps_inactive_strings_hint'),
                style: const TextStyle(fontSize: 11, color: Colors.amberAccent),
              ),
            ),
          ),
        if (isManualMode)
          const Padding(
            padding: EdgeInsets.only(top: 4.0, left: 2.0, right: 2.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Duration tip: "16th" follows the Rhythm pattern below; "8th" and "Quarter" lock per-note durations.',
                key: Key('manual_duration_honesty_hint'),
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
          ),
        
        if (!isManualMode && StudioSystems.hint(selectedSystem).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4.0, left: 2.0, right: 2.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(StudioSystems.hint(selectedSystem), style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ),
          ),

        if (selectedSystem == StudioSystems.customNps)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: NpsEditor(profile: npsParsed, onChanged: onCustomNpsChanged),
          ),

        if (!isManualMode && npsWarnings.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: _NpsWarnings(messages: npsWarnings),
          ),
          
        if (isManualMode)
          Container(
            margin: const EdgeInsets.only(top: 12.0, bottom: 4.0),
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.blue.shade900.withValues(alpha: 0.3), 
              borderRadius: BorderRadius.circular(8), 
              border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.5))
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: const Icon(Icons.arrow_back_ios, size: 18), tooltip: "Move cursor left", onPressed: hasManualNotes ? onCursorLeft : null),
                DropdownButton<String>(
                  value: manualSelectedDuration,
                  underline: const SizedBox(),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13),
                  items: const [
                    DropdownMenuItem(value: "Quarter", child: Text("Quarter")),
                    DropdownMenuItem(value: "8th", child: Text("8th")),
                    DropdownMenuItem(value: "16th", child: Text("16th")),
                  ],
                  onChanged: onManualDurationChanged,
                ),
                IconButton(icon: const Icon(Icons.space_bar), tooltip: "Insert a rest at the cursor", onPressed: onInsertRest),
                IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), tooltip: "Delete notes...", onPressed: hasManualNotes ? onDeleteMenu : null),
                IconButton(icon: const Icon(Icons.arrow_forward_ios, size: 18), tooltip: "Move cursor right", onPressed: hasManualNotes ? onCursorRight : null),
              ]
            )
          ),
          
        if (!isManualMode)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(
              children: [
                Text(
                  "${(isDescending || (selectedSystem != StudioSystems.singleString && startString < endString)) ? 'Lowest Fret' : 'Start Fret'}: $startFret",
                ),
                Expanded(
                  child: Slider(
                    value: ParamRanges.startFret.clamp(startFret).toDouble(),
                    min: ParamRanges.startFret.min.toDouble(),
                    max: ParamRanges.startFret.max.toDouble(),
                    divisions: ParamRanges.startFret.max - ParamRanges.startFret.min,
                    label: startFret.toString(),
                    onChanged: (val) => onStartFretChanged(val.toInt()),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Amber notice for runs that lose notes above fret 24 or skip scale notes.
class _NpsWarnings extends StatelessWidget {
  final List<String> messages;
  const _NpsWarnings({required this.messages});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0x1AFFB300),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0x66FFB300)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, size: 18, color: Colors.amber),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final String m in messages) Text(m, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
