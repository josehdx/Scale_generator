import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/widgets/studio/formatting_section.dart';
import 'package:tab_generator/widgets/studio/studio_components.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.
//
// Reported bug: the Rests/Loop gap number box did not show its digits fully.
// Root cause: Guitar Sound, the Inter.Break/Inter.Length pair, and Loop gap
// shared one row at flex 4:5:2 (of 11); Loop gap got only ~18% of the row's
// width. Fix: Guitar Sound moved to its own full-width row, and the three
// number fields now split the remaining row into equal thirds.

Widget harness() {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: FormattingSection(
          selectedRhythmPattern: 'Straight 16ths',
          availableRhythmPatterns: const ['Straight 16ths', 'Custom Pattern'],
          selectedTimeSignature: 'Auto',
          availableTimeSignatures: const ['Auto', '4/4'],
          tempo: 120,
          measuresPerLine: 1,
          patternMultiplier: 1,
          currentNps: '8.0',
          customRhythmController: TextEditingController(),
          customAccentController: TextEditingController(),
          selectedInstrumentKey: 'Acoustic Guitar (nylon)',
          availableInstruments: const ['Acoustic Guitar (nylon)', 'Distortion Guitar'],
          breakInterval: 0,
          breakLength: 0,
          endRests: 64, // the maximum, two digits - the exact case that was clipped
          onRhythmChanged: (_) {},
          onTimeSignatureChanged: (_) {},
          onTempoChanged: (_) {},
          onMeasuresChanged: (_) {},
          onPatternMultiplierChanged: (_) {},
          onCustomRhythmChanged: (_) {},
          onCustomAccentChanged: (_) {},
          onInstrumentChanged: (_) {},
          onBreakIntervalChanged: (_) {},
          onBreakLengthChanged: (_) {},
          onEndRestsChanged: (_) {},
        ),
      ),
    ),
  );
}

Finder numberField(String label) =>
    find.byWidgetPredicate((Widget w) => w is StudioNumberField && w.label == label);

void main() {
  group('5. Loop gap / Rests field width', () {
    testWidgets('Guitar Sound now has its own full-width row', (tester) async {
      await tester.pumpWidget(harness());
      final Finder guitarSound = find.byWidgetPredicate((Widget w) => w is StudioDropdown && w.label == 'Guitar Sound');
      final double guitarSoundWidth = tester.getSize(guitarSound).width;
      final double loopGapWidth = tester.getSize(numberField('Loop gap')).width;
      // Guitar Sound used to share flex 4 of 11 with Loop gap's flex 2; now it
      // is alone on its row, so it must be noticeably wider than a single
      // number field sharing a row with two others.
      expect(guitarSoundWidth, greaterThan(loopGapWidth * 2));
    });

    testWidgets('Inter. Break, Inter. Length and Loop gap are now comparable widths (roughly equal thirds)', (tester) async {
      await tester.pumpWidget(harness());
      final double breakWidth = tester.getSize(numberField('Inter. Break')).width;
      final double lengthWidth = tester.getSize(numberField('Inter. Length')).width;
      final double loopGapWidth = tester.getSize(numberField('Loop gap')).width;

      expect(breakWidth, closeTo(lengthWidth, 1.0));
      // Before the fix, Loop gap's flex share (2/11) was less than half of the
      // Inter pair's combined share (5/11) divided between two fields
      // (~2.3/11 each) -- i.e. almost as narrow as half a field. Now all three
      // are within the same ballpark (flex 1:1:1 of the row, once Guitar Sound
      // is out of the way).
      expect(loopGapWidth, greaterThan(breakWidth * 0.75));
      expect(loopGapWidth, lessThan(breakWidth * 1.5));
    });

    testWidgets('a 2-digit value (the maximum, 64) renders with no layout overflow', (tester) async {
      await tester.pumpWidget(harness());
      expect(tester.takeException(), isNull);
      expect(find.text('64'), findsOneWidget);
    });

    testWidgets('Loop gap is comfortably wider than a bare 2-digit minimum (not just "less bad")', (tester) async {
      await tester.pumpWidget(harness());
      // A regression guard with an absolute floor, not just a relative one:
      // on a standard 800dp-wide test surface the field should land well
      // above a bare-minimum width for 2 digits plus a border and padding.
      expect(tester.getSize(numberField('Loop gap')).width, greaterThan(70));
    });
  });
}
