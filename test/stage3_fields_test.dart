import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/models/param_ranges.dart';
import 'package:tab_generator/models/preset_sanitizer.dart';
import 'package:tab_generator/models/studio_systems.dart';
import 'package:tab_generator/scale_engine.dart';
import 'package:tab_generator/utils/field_validators.dart';
import 'package:tab_generator/utils/tab_sequence_builder.dart';
import 'package:tab_generator/widgets/studio/studio_components.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.

void main() {
  group('3.2 one range table', () {
    test('clamp and contains', () {
      expect(ParamRanges.tempo.clamp(0), 40);
      expect(ParamRanges.tempo.clamp(999), 300);
      expect(ParamRanges.tempo.clamp(120), 120);
      expect(ParamRanges.patternMultiplier.clamp(0), 1);
      expect(ParamRanges.startFret.contains(24), isTrue);
      expect(ParamRanges.startFret.contains(25), isFalse);
    });

    test('the start fret range matches the engine (24 frets), not the old slider (20)', () {
      expect(ParamRanges.startFret.max, 24);
    });

    test('the sanitizer uses the same ranges', () {
      LickPreset heal(Map<String, dynamic> json) => PresetSanitizer.sanitizeFields(
            LickPreset.fromJson(json),
            keys: ScaleEngine().noteMap.keys.toSet(),
            scales: ScaleEngine().scaleFormulas.keys.toSet(),
            tunings: ScaleEngine().tunings.keys.toSet(),
            systems: {StudioSystems.fretWindow},
            pathways: {'Straight Linear'},
            directions: {'One-Way (Ascend)'},
            timeSignatures: {'Auto'},
            rhythms: {'Straight 16ths'},
            instrumentIndexes: {27},
          );
      final high = heal({'startFret': 30, 'tempo': 999, 'patternMultiplier': 0, 'endRests': 500});
      expect(high.startFret, 24);
      expect(high.tempo, 300);
      expect(high.patternMultiplier, 1);
      expect(high.endRests, 64);
      expect(heal({'startFret': 24}).startFret, 24); // the slider used to stop at 20
      expect(heal({'tempo': 0}).tempo, 40);
    });
  });

  group('3.1 StudioNumberField shows the value that is really used', () {
    Future<List<int>> pumpField(WidgetTester tester, {required int start, int min = 1, int max = 32}) async {
      final List<int> changes = [];
      int value = start;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) => StudioNumberField(
              label: 'X Pattern',
              value: value,
              min: min,
              max: max,
              onChanged: (int v) {
                changes.add(v);
                setState(() => value = v);
              },
            ),
          ),
        ),
      ));
      return changes;
    }

    Future<void> typeAndCommit(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextFormField), text);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
    }

    testWidgets('a too-large value is clamped and the clamped value is shown', (tester) async {
      final changes = await pumpField(tester, start: 3);
      await typeAndCommit(tester, '99');
      expect(changes, [32]);
      expect(find.text('32'), findsOneWidget);
    });

    testWidgets('the old stale-display bug: clamped result equals the old value', (tester) async {
      // Value is already at the maximum; typing 99 used to leave "99" on screen
      // while the model kept 32.
      final changes = await pumpField(tester, start: 32);
      await typeAndCommit(tester, '99');
      expect(changes, isEmpty);
      expect(find.text('32'), findsOneWidget);
      expect(find.text('99'), findsNothing);
    });

    testWidgets('typing 0 where the minimum is 1 snaps back to 1', (tester) async {
      final changes = await pumpField(tester, start: 1);
      await typeAndCommit(tester, '0');
      expect(changes, isEmpty);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('only digits are accepted', (tester) async {
      final changes = await pumpField(tester, start: 5);
      await typeAndCommit(tester, 'abc12');
      expect(changes, [12]);
      expect(find.text('12'), findsOneWidget);
    });

    testWidgets('an empty field restores the old value', (tester) async {
      final changes = await pumpField(tester, start: 7);
      await typeAndCommit(tester, '');
      expect(changes, isEmpty);
      expect(find.text('7'), findsOneWidget);
    });
  });

  group('3.3 stepper auto-repeat is scaled to the range', () {
    test('holdStepFor', () {
      expect(StudioStepperField.holdStepFor(40, 300), 5); // tempo
      expect(StudioStepperField.holdStepFor(1, 32), 1); // X Pattern size
      expect(StudioStepperField.holdStepFor(0, 10), 1);
      expect(StudioStepperField.holdStepFor(0, 999), 5);
    });
  });

  group('3.6 feedback on free-text fields', () {
    test('rhythm: tokens 4, 8, 16 and 32 are supported', () {
      expect(FieldValidators.rhythm('16,16,8'), isNull);
      expect(FieldValidators.rhythm('16,16,8,4'), isNull);
      expect(FieldValidators.rhythm('32,4'), isNull);
      expect(FieldValidators.rhythm(''), isNull);
      expect(FieldValidators.rhythm('16,3'), 'Use 4, 8, 16 or 32; 3 plays as a 16th.');
      expect(FieldValidators.rhythm('3,64,3'), 'Use 4, 8, 16 or 32; 3, 64 play as 16ths.');
    });

    test('accent: values above 127 are capped', () {
      expect(FieldValidators.accent('1,0,0,0'), isNull);
      expect(FieldValidators.accent('100,127'), isNull);
      expect(FieldValidators.accent('1,200'), 'Accent values go from 0 to 127; 200 is capped at 127.');
    });

    test('indices: out of range indices are reported', () {
      expect(FieldValidators.indices('1, 2, 3', 8), isNull);
      expect(FieldValidators.indices('1, 9, 12', 8), 'Only 8 notes exist; 9, 12 are skipped.');
      expect(FieldValidators.indices('0, 2', 8), 'Indices start at 1; 0 is skipped.');
      expect(FieldValidators.indices('1, 25', 18), 'Only 18 notes exist; 25 is skipped.');
      expect(FieldValidators.indices('1, 2', 0), 'There are no notes to pick from yet.');
    });

    test('the builder reports how many notes the index sequence can pick from', () {
      final ScaleEngine engine = ScaleEngine();
      final TabSequenceBuilder builder = TabSequenceBuilder(engine: engine);
      final LickPreset p = LickPreset.fromJson({
        'key': 'A',
        'scale': 'Natural Minor',
        'tuning': 'Standard E',
        'system': StudioSystems.threeNps,
        'fragment': '6-1',
        'startFret': 5,
        'pathway': 'Custom Sequence (Indices)',
        'motifString': '1,2,25',
        'direction': 'One-Way (Ascend)',
        'rhythm': 'Straight 16ths',
        'endRests': 0,
      });
      final seq = builder.buildSequenceForPreset(p);
      expect(builder.lastBaseNoteCount, 18); // 6 strings x 3 notes
      expect(seq.length, 2); // index 25 does not exist and is skipped
      expect(FieldValidators.indices(p.motifString, builder.lastBaseNoteCount), 'Only 18 notes exist; 25 is skipped.');
    });
  });
}
