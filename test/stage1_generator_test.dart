// [atomic:stage3_grouped_scale_picker]
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/models/preset_sanitizer.dart';
import 'package:tab_generator/models/studio_systems.dart';
import 'package:tab_generator/scale_engine.dart';
import 'package:tab_generator/utils/tab_sequence_builder.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.
// Expected numbers were computed with an independent Python port of the
// generator and checked against the saved preset "E Harmonic Minor Lick bug".

LickPreset preset(Map<String, dynamic> json) => LickPreset.fromJson(Map<String, dynamic>.from(json));

Map<String, dynamic> npsPreset({
  String key = 'E',
  String scale = 'Harmonic Minor',
  int startFret = 12,
  String nps = '3,3,4,3,4,3',
  String fragment = '6-1',
  String system = 'Custom Notes-Per-String',
}) =>
    {
      'key': key,
      'scale': scale,
      'tuning': 'Standard E',
      'system': system,
      'fragment': fragment,
      'customNps': nps,
      'startFret': startFret,
      'pathway': 'Straight Linear',
      'direction': 'One-Way (Ascend)',
      'rhythm': 'Straight 16ths',
      'timeSignature': '7/4',
      'endRests': 0,
    };

List<List<int>> stringFret(List<List<int>> seq) => seq.map((n) => [n[0], n[1]]).toList();

void main() {
  late ScaleEngine engine;
  late TabSequenceBuilder builder;
  setUp(() {
    engine = ScaleEngine();
    builder = TabSequenceBuilder(engine: engine);
  });

  group('1.1 NPS order: label order e,B,G,D,A,E (string 1 to 6)', () {
    test('profile 3,3,4,3,4,3 gives e3 B3 G4 D3 A4 E3, played from string 6 up', () {
      final seq = stringFret(builder.buildSequenceForPreset(preset(npsPreset())));
      expect(seq, [
        [6, 12], [6, 14], [6, 15], //          E: 3
        [5, 12], [5, 14], [5, 15], [5, 18], // A: 4
        [4, 14], [4, 16], [4, 17], //          D: 3
        [3, 14], [3, 16], [3, 17], [3, 20], // G: 4
        [2, 17], [2, 19], [2, 20], //          B: 3
        [1, 17], [1, 19], [1, 20], //          e: 3
      ]);
    });

    test('a different text gives different counts per string (text 3,4,3,4,3,3 = e3 B4 G3 D4 A3 E3)', () {
      final seq = stringFret(builder.buildSequenceForPreset(preset(npsPreset(nps: '3,4,3,4,3,3'))));
      final Map<int, int> perString = {};
      for (final n in seq) {
        perString[n[0]] = (perString[n[0]] ?? 0) + 1;
      }
      expect(perString, {6: 3, 5: 3, 4: 4, 3: 3, 2: 4, 1: 3});
    });
  });

  group('1.3 / 1.4 the run is checked against what was asked for', () {
    test('a complete run reports no problem', () {
      final NpsFit fit = builder.analyzeNpsFit(preset(npsPreset()))!;
      expect(fit.requestedTotal, 20);
      expect(fit.generatedTotal, 20);
      expect(fit.isShort, isFalse);
      expect(fit.hasGaps, isFalse);
    });

    test('a high start fret loses notes above fret 24 and says which strings', () {
      final NpsFit fit = builder.analyzeNpsFit(preset(npsPreset(startFret: 18)))!;
      expect(fit.requestedTotal, 20);
      expect(fit.generatedTotal, 18);
      expect(fit.isShort, isTrue);
      expect(fit.shortStrings, [2, 4]); // B and D got 2 of 3
      expect(fit.generated[2], 2);
      expect(fit.generated[4], 2);
    });

    test('too few notes per string skips scale notes between strings', () {
      // C Blues, 2 notes per string from fret 0: pitch 43 and 54 are never played.
      final NpsFit fit = builder.analyzeNpsFit(
          preset(npsPreset(key: 'C', scale: 'Blues Scale', startFret: 0, nps: '2,2,2,2,2,2')))!;
      expect(fit.isShort, isFalse);
      expect(fit.gaps, [
        [6, 5, 1],
        [4, 3, 1],
      ]);
      expect(fit.skippedTotal, 2);
    });

    test('only the strings in the range are analysed', () {
      final NpsFit fit = builder.analyzeNpsFit(preset(npsPreset(fragment: '4-2')))!;
      expect(fit.requested, {4: 3, 3: 4, 2: 3});
      expect(fit.generated, {4: 3, 3: 4, 2: 3});
    });

    test('3NPS is analysed too; other systems return null', () {
      final NpsFit fit = builder.analyzeNpsFit(
          preset(npsPreset(key: 'A', scale: 'Natural Minor', startFret: 5, system: StudioSystems.threeNps)))!;
      expect(fit.requestedTotal, 18);
      expect(fit.generatedTotal, 18);
      expect(builder.analyzeNpsFit(preset(npsPreset(system: StudioSystems.fretWindow))), isNull);
      expect(builder.analyzeNpsFit(preset(npsPreset(system: StudioSystems.manual))), isNull);
    });
  });

  group('1.8 / 1.7 engine hygiene', () {
    test('getScaleNotesCustomNPS does not reorder the caller\'s list', () {
      final List<int> strings = [1, 2, 3, 4, 5, 6];
      engine.getScaleNotesCustomNPS('A', 'Natural Minor', 5, strings, [3, 3, 3, 3, 3, 3]);
      expect(strings, [1, 2, 3, 4, 5, 6]);
    });

    test('an out of range string fragment is clamped to 1..6 instead of crashing', () {
      final seq = builder.buildSequenceForPreset(preset(npsPreset(fragment: '9-0')));
      expect(seq, isNotEmpty);
      for (final n in seq) {
        expect(n[0], inInclusiveRange(1, 6));
      }
    });
  });

  group('property sweep: every key x scale x start fret 0-20 (3NPS)', () {
    test('pitch rises on every note and no string gets more notes than asked', () {
      int runs = 0;
      for (final String key in engine.noteMap.keys) {
        for (final String scale in engine.scaleFormulas.keys) {
          for (int startFret = 0; startFret <= 20; startFret++) {
            final LickPreset p = preset(npsPreset(key: key, scale: scale, startFret: startFret, system: StudioSystems.threeNps));
            final seq = builder.buildSequenceForPreset(p);
            for (int i = 1; i < seq.length; i++) {
              final int prev = engine.openStrings[seq[i - 1][0]]! + seq[i - 1][1];
              final int cur = engine.openStrings[seq[i][0]]! + seq[i][1];
              expect(cur, greaterThan(prev), reason: '$key $scale @$startFret note $i');
            }
            final NpsFit fit = builder.analyzeNpsFit(p)!;
            for (final int s in fit.requested.keys) {
              expect(fit.generated[s]!, lessThanOrEqualTo(fit.requested[s]!), reason: '$key $scale @$startFret string $s');
            }
            runs++;
          }
        }
      }
      expect(runs, 12 * ScaleEngine().scaleFormulas.length * 21);
    });
  });

  group('1.5 "Box Position / CAGED" is now "Fret Window (4 frets)"', () {
    test('old presets keep working: the legacy name loads as the new one', () {
      expect(preset({'system': 'Box Position / CAGED'}).system, StudioSystems.fretWindow);
      expect(StudioSystems.migrate('Box Position / CAGED'), StudioSystems.fretWindow);
      expect(StudioSystems.migrate(StudioSystems.customNps), StudioSystems.customNps);
    });

    test('the old and the new name generate exactly the same notes', () {
      final Map<String, dynamic> base = npsPreset(key: 'A', scale: 'Minor Pentatonic', startFret: 5);
      final oldSeq = builder.buildSequenceForPreset(preset({...base, 'system': 'Box Position / CAGED'}));
      final newSeq = builder.buildSequenceForPreset(preset({...base, 'system': StudioSystems.fretWindow}));
      expect(oldSeq, isNotEmpty);
      expect(newSeq, oldSeq);
    });

    test('the sanitizer maps the legacy name to the new one', () {
      final healed = PresetSanitizer.sanitizeFields(
        preset({'system': 'Box Position / CAGED'}),
        keys: engine.noteMap.keys.toSet(),
        scales: engine.scaleFormulas.keys.toSet(),
        tunings: engine.tunings.keys.toSet(),
        systems: {StudioSystems.fretWindow, StudioSystems.manual},
        pathways: {'Straight Linear'},
        directions: {'One-Way (Ascend)'},
        timeSignatures: {'Auto', '7/4'},
        rhythms: {'Straight 16ths'},
        instrumentIndexes: {27},
      );
      expect(healed.system, StudioSystems.fretWindow);
    });

    test('window behaviour is unchanged: A minor pentatonic at fret 5 is box 1, at fret 6 it is cut', () {
      final all = [1, 2, 3, 4, 5, 6];
      expect(engine.getScaleNotesBox('A', 'Minor Pentatonic', 5, all), {
        1: [5, 8], 2: [5, 8], 3: [5, 7], 4: [5, 7], 5: [5, 7], 6: [5, 8],
      });
      expect(engine.getScaleNotesBox('A', 'Minor Pentatonic', 6, all), {
        1: [8], 2: [8], 3: [7, 9], 4: [7], 5: [7], 6: [8],
      });
    });

    test('every system has a hint except manual entry', () {
      for (final String s in [StudioSystems.fretWindow, StudioSystems.threeNps, StudioSystems.customNps, StudioSystems.singleString]) {
        expect(StudioSystems.hint(s), isNotEmpty, reason: s);
      }
      expect(StudioSystems.hint(StudioSystems.manual), isEmpty);
    });
  });

  group('1.2 saved NPS text is healed, not silently reshaped', () {
    String healNps(String nps) => PresetSanitizer.sanitizeFields(
          preset({'customNps': nps}),
          keys: engine.noteMap.keys.toSet(),
          scales: engine.scaleFormulas.keys.toSet(),
          tunings: engine.tunings.keys.toSet(),
          systems: {StudioSystems.fretWindow},
          pathways: {'Straight Linear'},
          directions: {'One-Way (Ascend)'},
          timeSignatures: {'Auto'},
          rhythms: {'Straight 16ths'},
          instrumentIndexes: {27},
        ).customNps;

    test('a valid text is stored in canonical form', () {
      expect(healNps('3, 3, 4, 3, 4, 3,'), '3,3,4,3,4,3');
      expect(healNps('3 3 4 3 4 3'), '3,3,4,3,4,3');
    });

    test('an invalid text becomes the plain 3-per-string default', () {
      expect(healNps(''), '3,3,3,3,3,3');
      expect(healNps('3,3,4'), '3,3,3,3,3,3');
      expect(healNps('3,3,4,3,4,12'), '3,3,3,3,3,3');
    });
  });
}
