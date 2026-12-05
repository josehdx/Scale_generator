import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/models/motif_token.dart';
import 'package:tab_generator/models/preset_sanitizer.dart';
import 'package:tab_generator/scale_engine.dart';
import 'package:tab_generator/utils/direction_rules.dart';
import 'package:tab_generator/utils/tab_sequence_builder.dart';
import 'package:tab_generator/widgets/studio/pathways_section.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.

LickPreset preset(Map<String, dynamic> json) => LickPreset.fromJson(Map<String, dynamic>.from(json));

const List<String> allDirections = [
  'Ascend -> Descend', 'Descend -> Ascend', 'One-Way (Ascend)', 'One-Way (Descend)',
];

void main() {
  late ScaleEngine engine;
  late TabSequenceBuilder builder;
  setUp(() {
    engine = ScaleEngine();
    builder = TabSequenceBuilder(engine: engine);
  });

  group('5.1 strings decide the sweep, the direction text agrees', () {
    test('what each direction text means', () {
      expect(DirectionRules.startsAscending('One-Way (Ascend)'), isTrue);
      expect(DirectionRules.startsAscending('Ascend -> Descend'), isTrue);
      expect(DirectionRules.startsAscending('One-Way (Descend)'), isFalse);
      expect(DirectionRules.startsAscending('Descend -> Ascend'), isFalse);
      expect(DirectionRules.startsAscending('???'), isNull);
    });

    test('string order: 6 to 1 rises, 1 to 6 falls, same string has no sweep', () {
      expect(DirectionRules.stringsAscend(6, 1), isTrue);
      expect(DirectionRules.stringsAscend(1, 6), isFalse);
      expect(DirectionRules.stringsAscend(3, 3), isNull);
    });

    test('flip', () {
      expect(DirectionRules.flip('One-Way (Ascend)'), 'One-Way (Descend)');
      expect(DirectionRules.flip('Descend -> Ascend'), 'Ascend -> Descend');
      expect(DirectionRules.flip(DirectionRules.flip('Ascend -> Descend')), 'Ascend -> Descend');
    });

    test('matching corrects only a contradiction', () {
      expect(DirectionRules.matching('One-Way (Ascend)', 1, 6), 'One-Way (Descend)'); // the reported case
      expect(DirectionRules.matching('Ascend -> Descend', 1, 6), 'Descend -> Ascend');
      expect(DirectionRules.matching('One-Way (Descend)', 6, 1), 'One-Way (Ascend)');
      expect(DirectionRules.matching('One-Way (Ascend)', 6, 1), 'One-Way (Ascend)'); // already agrees
      expect(DirectionRules.matching('One-Way (Ascend)', 3, 3), 'One-Way (Ascend)'); // no sweep
      expect(DirectionRules.matching('whatever', 1, 6), 'whatever');
    });

    test('the sweep really follows the strings (this is why the label was wrong)', () {
      Map<String, dynamic> base(String fragment, String direction) => {
            'key': 'A', 'scale': 'Natural Minor', 'tuning': 'Standard E', 'system': 'Fret Window (4 frets)',
            'fragment': fragment, 'startFret': 5, 'pathway': 'Straight Linear', 'direction': direction,
            'rhythm': 'Straight 16ths', 'endRests': 0,
          };
      final up = builder.buildSequenceForPreset(preset(base('6-1', 'One-Way (Ascend)')));
      final contradictory = builder.buildSequenceForPreset(preset(base('1-6', 'One-Way (Ascend)')));
      expect(up.first[0], 6); // starts on the low E string
      expect(contradictory.first[0], 1); // "Ascend" label, but it starts on the high e string
    });

    test('healing the label never changes the notes', () {
      LickPreset heal(LickPreset p) => PresetSanitizer.sanitizeFields(
            p,
            keys: engine.noteMap.keys.toSet(),
            scales: engine.scaleFormulas.keys.toSet(),
            tunings: engine.tunings.keys.toSet(),
            systems: {'Fret Window (4 frets)', 'Single String Horizontal'},
            pathways: {'Straight Linear'},
            directions: allDirections.toSet(),
            timeSignatures: {'Auto'},
            rhythms: {'Straight 16ths'},
            instrumentIndexes: {27},
          );
      for (final String direction in allDirections) {
        for (final String fragment in ['6-1', '1-6', '4-2', '2-4']) {
          final LickPreset original = preset({
            'key': 'A', 'scale': 'Natural Minor', 'tuning': 'Standard E', 'system': 'Fret Window (4 frets)',
            'fragment': fragment, 'startFret': 5, 'pathway': 'Straight Linear', 'direction': direction,
            'rhythm': 'Straight 16ths', 'endRests': 0,
          });
          final LickPreset healed = heal(original);
          final List<String> parts = fragment.split('-');
          final bool? stringsUp = DirectionRules.stringsAscend(int.parse(parts[0]), int.parse(parts[1]));
          expect(DirectionRules.startsAscending(healed.direction), stringsUp, reason: '$direction on $fragment');
          expect(builder.buildSequenceForPreset(healed), builder.buildSequenceForPreset(original),
              reason: '$direction on $fragment');
        }
      }
    });

    test('single string presets are left alone', () {
      final LickPreset healed = PresetSanitizer.sanitizeFields(
        preset({'system': 'Single String Horizontal', 'fragment': '3', 'direction': 'One-Way (Descend)'}),
        keys: engine.noteMap.keys.toSet(),
        scales: engine.scaleFormulas.keys.toSet(),
        tunings: engine.tunings.keys.toSet(),
        systems: {'Single String Horizontal'},
        pathways: {'Straight Linear'},
        directions: allDirections.toSet(),
        timeSignatures: {'Auto'},
        rhythms: {'Straight 16ths'},
        instrumentIndexes: {27},
      );
      expect(healed.direction, 'One-Way (Descend)');
    });
  });

  group('5.3 the motif palette and the warning use the real notes', () {
    Map<String, dynamic> motifPreset({
      String system = '3-Note-Per-String (3NPS)',
      String motif = 'L1,H3,L4',
      String nps = '3,3,3,3,3,3',
      String key = 'A',
      String scale = 'Natural Minor',
      int startFret = 5,
    }) =>
        {
          'key': key, 'scale': scale, 'tuning': 'Standard E', 'system': system, 'fragment': '6-1',
          'customNps': nps, 'startFret': startFret, 'pathway': 'Custom Motif Builder', 'motifString': motif,
          'direction': 'One-Way (Ascend)', 'rhythm': 'Straight 16ths', 'endRests': 0,
        };

    test('3NPS: 3 notes per string, so L4 is clamped on every string pair', () {
      final MotifInfo info = builder.analyzeMotif(preset(motifPreset()))!;
      expect(info.maxNotes, 3);
      expect(info.fit!.total, 15); // 3 tokens x 5 string pairs
      expect(info.fit!.clamped, 5);
      expect(info.fit!.clampedTokens, ['L4']);
    });

    test('a motif that only uses existing notes has nothing clamped', () {
      final MotifInfo info = builder.analyzeMotif(preset(motifPreset(motif: 'L1,H2,L3,H3')))!;
      expect(info.fit!.clamped, 0);
      expect(info.fit!.clampedTokens, isEmpty);
    });

    test('custom NPS: only the strings that are short clamp', () {
      // profile e..E = 3,4,3,4,3,3  ->  E3 A3 D4 G3 B4 e3
      final MotifInfo info = builder.analyzeMotif(preset(motifPreset(
        system: 'Custom Notes-Per-String', motif: 'L4', nps: '3,4,3,4,3,3', key: 'E', scale: 'Harmonic Minor', startFret: 12,
      )))!;
      expect(info.maxNotes, 4);
      expect(info.fit!.total, 5);
      expect(info.fit!.clamped, 3); // low strings E, A and G have 3 notes; D and B have 4
    });

    test('fret window and single string report their size; manual has none', () {
      final window = builder.analyzeMotif(preset(motifPreset(system: 'Fret Window (4 frets)', motif: 'L1', key: 'A', scale: 'Minor Pentatonic')))!;
      expect(window.maxNotes, 2);
      final single = builder.analyzeMotif(preset({
        'key': 'A', 'scale': 'Minor Pentatonic', 'tuning': 'Standard E', 'system': 'Single String Horizontal',
        'fragment': '6', 'startFret': 5, 'pathway': 'Custom Motif Builder', 'motifString': '1,2',
      }))!;
      expect(single.maxNotes, greaterThanOrEqualTo(5));
      expect(single.fit, isNull);
      expect(builder.analyzeMotif(preset({'system': 'Manual Entry'})), isNull);
    });

    test('analysis matches what the generator really does: a clamped L4 is exactly L3', () {
      final seq4 = builder.buildSequenceForPreset(preset(motifPreset()));
      final seq3 = builder.buildSequenceForPreset(preset(motifPreset(motif: 'L1,H3,L3')));
      expect(seq4.length, 15);
      expect(seq4, seq3); // on 3NPS the 4th note of a string does not exist and repeats the 3rd
    });

    Widget section({int? size, String? warning}) => MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PathwaysSection(
                selectedPathway: 'Custom Motif Builder',
                availablePathways: const ['Custom Motif Builder'],
                selectedDirection: 'One-Way (Ascend)',
                availableDirections: const ['One-Way (Ascend)'],
                selectedSystem: '3-Note-Per-String (3NPS)',
                motifTokens: [MotifToken('a', 'L1')],
                customSequenceController: TextEditingController(),
                onPathwayChanged: (_) {},
                onDirectionChanged: (_) {},
                onMotifAdded: (_) {},
                onMotifRemoved: (_) {},
                onMotifReordered: (_, __) {},
                onClearMotifs: () {},
                onCustomSequenceChanged: (_) {},
                motifPaletteSize: size,
                motifWarning: warning,
              ),
            ),
          ),
        );

    testWidgets('the palette offers only the notes that exist', (tester) async {
      await tester.pumpWidget(section(size: 3));
      expect(find.text('Low 3'), findsOneWidget);
      expect(find.text('High 3'), findsOneWidget);
      expect(find.text('Low 4'), findsNothing);
      expect(find.text('High 4'), findsNothing);
    });

    testWidgets('a 3NPS position without a size no longer offers 6 notes', (tester) async {
      await tester.pumpWidget(section());
      expect(find.text('Low 3'), findsOneWidget);
      expect(find.text('Low 4'), findsNothing);
    });

    testWidgets('the warning is shown under the motif timeline', (tester) async {
      await tester.pumpWidget(section(size: 3, warning: 'Low 4 goes past the last note of a short string and repeats it.'));
      expect(find.textContaining('goes past the last note'), findsOneWidget);
    });
  });
}
