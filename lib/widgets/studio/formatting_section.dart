import 'package:flutter/material.dart';
import '../../models/param_ranges.dart';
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

  /// Notes/sec of the fastest note when it differs from the average (e.g. the
  /// 16ths of a gallop); null when every note has the same speed.
  final String? peakNps;
  final TextEditingController customRhythmController;
  final TextEditingController customAccentController;
  final String selectedInstrumentKey;
  final List<String> availableInstruments;
  final int breakInterval;
  final int breakLength;
  final int endRests;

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
    this.customRhythmWarning,
    this.customAccentWarning,
  });

  @override
  Widget build(BuildContext context) {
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
                onChanged: onTempoChanged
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
                onChanged: onMeasuresChanged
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
                onChanged: onPatternMultiplierChanged
              ),
            ),
          ],
        ),
        const _Caption('Bars/Row: bars per line of the tab (0 = the whole tab on one line).'),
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
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)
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
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: StudioTextField(
            label: "Accent Pattern (1=Max Velocity, 0=Normal)",
            hintText: "e.g., 1,0,0,0",
            controller: customAccentController,
            onChanged: onCustomAccentChanged,
            numberList: true,
            warningText: customAccentWarning,
          ),
        ),
        // Guitar Sound gets its own full-width row: instrument names can be long,
        // and it used to crowd out the three number fields below.
        StudioDropdown(label: 'Guitar Sound', value: selectedInstrumentKey, items: availableInstruments, onChanged: onInstrumentChanged),
        const SizedBox(height: 8),
        // The three fields below used to share one row with Guitar Sound at
        // flex 4:5:2 (of 11) -- Loop gap got only ~18% of the row's width, too
        // narrow to show a 2-digit value like "64" in full. They now split an
        // uncrowded row into three equal thirds (flex 2 for the two fields
        // inside the amber box = 1 each, flex 1 for Loop gap).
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
                    Expanded(child: StudioNumberField(label: 'Inter. Break', value: breakInterval, min: ParamRanges.breakInterval.min, max: ParamRanges.breakInterval.max, onChanged: onBreakIntervalChanged)),
                    const SizedBox(width: 6),
                    Expanded(child: StudioNumberField(label: 'Inter. Length', value: breakLength, min: ParamRanges.breakLength.min, max: ParamRanges.breakLength.max, onChanged: onBreakLengthChanged)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(flex: 1, child: StudioNumberField(label: 'Loop gap', value: endRests, min: ParamRanges.endRests.min, max: ParamRanges.endRests.max, onChanged: onEndRestsChanged)),
          ],
        ),
        const _Caption('Inter. Break: pause after every N notes, lasting Inter. Length silent notes (0 in either = no pause). Loop gap: silent notes added at the end, so loops breathe before they repeat.'),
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
