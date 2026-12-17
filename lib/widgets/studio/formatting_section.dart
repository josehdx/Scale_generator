// [atomic:ui_honesty_stage2_of_4]
// [atomic:stage1_context_disabled_controls]
// [atomic:option4_stage2_accent_grouping_ui]
import 'package:flutter/material.dart';
import '../../models/param_ranges.dart';
import '../../utils/accent_grouping.dart';
import '../../utils/studio_control_rules.dart';
import 'studio_components.dart';

class FormattingSection extends StatelessWidget {
  final String selectedRhythmPattern;
  final List<String> availableRhythmPatterns;
  final String selectedTimeSignature;
  final List<String> availableTimeSignatures;
  final int tempo;
  final int measuresPerLine;
  final int patternMultiplier;
  final String currentNps;

  /// Notes/sec of the fastest note when it differs from the average.
  final String? peakNps;
  final TextEditingController customRhythmController;
  final TextEditingController customAccentController;
  final String selectedInstrumentKey;
  final List<String> availableInstruments;
  final int breakInterval;
  final int breakLength;
  final int endRests;

  /// Optional Accent Grouping inheritance controls.
  final String selectedAccentGrouping;
  final List<String> availableAccentGroupings;
  final Set<String> disabledAccentGroupings;
  final Map<String, String> disabledAccentGroupingReasons;
  final ValueChanged<String?>? onAccentGroupingChanged;
  final String? accentGroupingCaption;

  /// Active lick/group size repeated by `X Pattern` when [patternMultiplier] > 1.
  final int? lickLengthForMultiplier;

  /// Feedback for the free-text fields (null = everything is used as typed).
  final String? customRhythmWarning;
  final String? customAccentWarning;

  final ValueChanged<String?> onRhythmChanged;
  final ValueChanged<String?> onTimeSignatureChanged;
  final ValueChanged<int> onTempoChanged;
  final ValueChanged<int> onMeasuresChanged;
  final ValueChanged<int> onPatternMultiplierChanged;
  final ValueChanged<String> onCustomRhythmChanged;
  final ValueChanged<String> onCustomAccentChanged;
  final ValueChanged<String?> onInstrumentChanged;
  final ValueChanged<int> onBreakIntervalChanged;
  final ValueChanged<int> onBreakLengthChanged;
  final ValueChanged<int> onEndRestsChanged;

  const FormattingSection({
    super.key,
    required this.selectedRhythmPattern,
    required this.availableRhythmPatterns,
    required this.selectedTimeSignature,
    required this.availableTimeSignatures,
    required this.tempo,
    required this.measuresPerLine,
    required this.patternMultiplier,
    required this.currentNps,
    this.peakNps,
    required this.customRhythmController,
    required this.customAccentController,
    required this.selectedInstrumentKey,
    required this.availableInstruments,
    required this.breakInterval,
    required this.breakLength,
    required this.endRests,
    required this.onRhythmChanged,
    required this.onTimeSignatureChanged,
    required this.onTempoChanged,
    required this.onMeasuresChanged,
    required this.onPatternMultiplierChanged,
    required this.onCustomRhythmChanged,
    required this.onCustomAccentChanged,
    required this.onInstrumentChanged,
    required this.onBreakIntervalChanged,
    required this.onBreakLengthChanged,
    required this.onEndRestsChanged,
    this.selectedAccentGrouping = AccentGrouping.autoLick,
    this.availableAccentGroupings = AccentGrouping.all,
    this.disabledAccentGroupings = const <String>{},
    this.disabledAccentGroupingReasons = const <String, String>{},
    this.onAccentGroupingChanged,
    this.accentGroupingCaption,
    this.lickLengthForMultiplier,
    this.customRhythmWarning,
    this.customAccentWarning,
  });

  @override
  Widget build(BuildContext context) {
    final String? effectiveAccentWarning = customAccentWarning ??
        StudioControlRules.lowVelocityAccentNotice(customAccentController.text);
    final bool breakLengthEnabled = StudioControlRules.isBreakLengthEnabled(breakInterval);

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              flex: 5,
              child: StudioDropdown(
                label: 'Rhythm',
                value: selectedRhythmPattern,
                items: availableRhythmPatterns,
                onChanged: onRhythmChanged,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: StudioDropdown(
                label: 'Time Sig.',
                value: selectedTimeSignature,
                items: availableTimeSignatures,
                onChanged: onTimeSignatureChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              flex: 4,
              child: StudioStepperField(
                label: 'Tempo',
                value: tempo,
                min: ParamRanges.tempo.min,
                max: ParamRanges.tempo.max,
                onChanged: onTempoChanged,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: StudioNumberField(
                label: 'Bars/Row',
                value: measuresPerLine,
                min: ParamRanges.measuresPerLine.min,
                max: ParamRanges.measuresPerLine.max,
                onChanged: onMeasuresChanged,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: StudioNumberField(
                label: 'X Pattern',
                value: patternMultiplier,
                min: ParamRanges.patternMultiplier.min,
                max: ParamRanges.patternMultiplier.max,
                onChanged: onPatternMultiplierChanged,
              ),
            ),
          ],
        ),
        const _Caption('Bars/Row: bars per line of the tab (0 = the whole tab on one line).'),
        if (patternMultiplier > 1)
          _Caption(
            'X Pattern: repeats each ${lickLengthForMultiplier ?? 4}-note group ${patternMultiplier}x before advancing.',
          ),
        Padding(
          padding: const EdgeInsets.only(top: 12.0, bottom: 8.0),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Speed:", style: TextStyle(fontSize: 12, color: Colors.grey)),
                Text(
                  peakNps != null ? "$currentNps avg | $peakNps peak notes/sec" : "$currentNps notes/sec",
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent),
                ),
              ],
            ),
          ),
        ),
        if (selectedRhythmPattern == "Custom Pattern")
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: StudioTextField(
              label: "Custom Rhythm Pattern",
              hintText: "e.g. 16,16,8,4",
              controller: customRhythmController,
              onChanged: onCustomRhythmChanged,
              numberList: true,
              warningText: customRhythmWarning,
            ),
          ),
        if (onAccentGroupingChanged != null) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: StudioDropdown(
              key: const Key('accent_grouping_dropdown'),
              label: 'Accent Grouping',
              value: selectedAccentGrouping,
              items: availableAccentGroupings,
              disabledItems: disabledAccentGroupings,
              disabledItemReasons: disabledAccentGroupingReasons,
              onChanged: onAccentGroupingChanged!,
            ),
          ),
          if (accentGroupingCaption != null && accentGroupingCaption!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: _Caption(accentGroupingCaption!),
            ),
        ],
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: StudioTextField(
            key: const Key('accent_pattern_text_field'),
            label: "Accent Pattern (1=Max Velocity, 0=Normal)",
            hintText: "e.g., 1,0,0,0 (or 20-127 MIDI velocity)",
            controller: customAccentController,
            onChanged: onCustomAccentChanged,
            numberList: true,
            warningText: effectiveAccentWarning,
          ),
        ),
        StudioDropdown(
          label: 'Guitar Sound',
          value: selectedInstrumentKey,
          items: availableInstruments,
          onChanged: onInstrumentChanged,
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.only(top: 4, bottom: 4, left: 6, right: 6),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: StudioNumberField(
                        label: 'Inter. Break',
                        value: breakInterval,
                        min: ParamRanges.breakInterval.min,
                        max: ParamRanges.breakInterval.max,
                        onChanged: onBreakIntervalChanged,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: StudioNumberField(
                        key: const Key('inter_length_number_field'),
                        label: 'Inter. Length',
                        value: breakLengthEnabled ? breakLength : 0,
                        min: ParamRanges.breakLength.min,
                        max: ParamRanges.breakLength.max,
                        enabled: breakLengthEnabled,
                        disabledReason: StudioControlRules.breakLengthDisabledReason,
                        onChanged: onBreakLengthChanged,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 1,
              child: StudioNumberField(
                label: 'Loop gap',
                value: endRests,
                min: ParamRanges.endRests.min,
                max: ParamRanges.endRests.max,
                onChanged: onEndRestsChanged,
              ),
            ),
          ],
        ),
        const _Caption(
          'Inter. Break: pause after every N notes, lasting Inter. Length silent notes (0 in either = no pause). '
          'Loop gap: silent rest notes inserted after the tab or selected group.',
        ),
      ],
    );
  }
}

class _Caption extends StatelessWidget {
  final String text;
  const _Caption(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4.0, left: 2.0, right: 2.0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(text, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ),
    );
  }
}
