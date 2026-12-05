import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/models/preset_sanitizer.dart';
import 'package:tab_generator/scale_engine.dart';
import 'package:tab_generator/utils/lick_length.dart';
import 'package:tab_generator/utils/tab_sequence_builder.dart';
import 'package:tab_generator/utils/time_signature.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.

LickPreset preset(Map<String, dynamic> json) => LickPreset.fromJson(Map<String, dynamic>.from(json));

const String motif10 = 'L2,L1,L2,H1,H2,H1,L2,L1,L2,L1';

void main() {
  late TabSequenceBuilder builder;
  setUp(() => builder = TabSequenceBuilder(engine: ScaleEngine()));

  group('4.4 time signatures with /8', () {
    test('parse', () {
      expect(TimeSig.parse('7/4')!.quarterNotes, 7.0);
      expect(TimeSig.parse('6/8')!.quarterNotes, 3.0);
      expect(TimeSig.parse('7/8')!.quarterNotes, 3.5);
      expect(TimeSig.parse('12/8')!.label, '12/8');
      expect(TimeSig.parse('Auto'), isNull);
      expect(TimeSig.parse('4/3'), isNull);
      expect(TimeSig.parse('0/4'), isNull);
      expect(TimeSig.parse('x/4'), isNull);
    });

    test('notes per bar', () {
      expect(builder.calculateNotesPerMeasure('7/4', 'Straight 16ths'), 28); // the bug-report preset
      expect(builder.calculateNotesPerMeasure('6/8', 'Straight 16ths'), 12); // 3 quarters
      expect(builder.calculateNotesPerMeasure('7/8', 'Straight 16ths'), 14); // 3.5 quarters
      expect(builder.calculateNotesPerMeasure('6/8', 'Straight 8ths'), 6);
      expect(builder.calculateNotesPerMeasure('3/8', 'Straight 8ths'), 3);
      expect(builder.calculateNotesPerMeasure('12/8', 'Straight 16ths'), 24);
      expect(builder.calculateNotesPerMeasure('7/8', 'Gallop (8-16-16)'), 10);
      // x/4 results are unchanged
      expect(builder.calculateNotesPerMeasure('3/4', 'Straight 8ths'), 6);
      expect(builder.calculateNotesPerMeasure('5/4', 'Straight 16ths'), 20);
    });

    test('6/4 and 6/8 are different bars', () {
      expect(builder.calculateNotesPerMeasure('6/4', 'Straight 16ths'), 24);
      expect(builder.calculateNotesPerMeasure('6/8', 'Straight 16ths'), 12);
    });
  });

  group('4.1 lick length: what accents span and X Pattern repeats', () {
    int lick(String system, String pathway, {int tokens = 0, int indices = 0}) =>
        LickLength.of(system: system, pathway: pathway, motifTokens: tokens, indexCount: indices);

    test('motif tokens, indices and triplet define the lick', () {
      expect(lick('Fret Window (4 frets)', 'Custom Motif Builder', tokens: 10), 10);
      expect(lick('Custom Notes-Per-String', 'Custom Sequence (Indices)', indices: 6), 6);
      expect(lick('Fret Window (4 frets)', '3-Step Triplet'), 3);
    });

    test('everything else is one beat of 16ths = 4; empty motif falls back to 4', () {
      expect(lick('Fret Window (4 frets)', 'Straight Linear', tokens: 10), 4);
      expect(lick('Fret Window (4 frets)', 'Custom Motif Builder'), 4);
      expect(lick('Manual Entry', 'Custom Motif Builder', tokens: 10), 4);
    });

    test('accent helpers', () {
      expect(LickLength.autoAccent(10), '1,0,0,0,0,0,0,0,0,0');
      expect(LickLength.autoAccent(0), '1');
      expect(LickLength.isAutoAccent('1,0,0,0'), isTrue);
      expect(LickLength.isAutoAccent(''), isTrue);
      expect(LickLength.isAutoAccent('1,0,0,1'), isFalse);
      expect(LickLength.isAutoAccent('0,1'), isFalse);
      expect(LickLength.resizeAccent('1,0,0,1,0', 8), '1,0,0,1,0,0,0,0');
      expect(LickLength.resizeAccent('1,0,0,1,0,0', 4), '1,0,0,1');
    });
  });

  group('4.1 accent length follows the lick (sanitizer)', () {
    LickPreset p({String pathway = 'Custom Motif Builder', String accent = '1,0,0,0,0,0,0', String time = '7/4', String motif = motif10}) =>
        preset({'system': 'Custom Notes-Per-String', 'pathway': pathway, 'motifString': motif, 'customAccentString': accent, 'timeSignature': time});

    test('the bug-report case: 10-token motif at 7/4 gets 10 accent values, not 7', () {
      final (healed, issues) = PresetSanitizer.validateAndSanitize(p());
      expect(healed.customAccentString, '1,0,0,0,0,0,0,0,0,0');
      expect(issues, isEmpty); // the automatic pattern just follows the lick
    });

    test('the time signature no longer changes it', () {
      final a = PresetSanitizer.validateAndSanitize(p(time: '7/4', accent: '1,0,0,0,0,0,0,0,0,0')).$1;
      final b = PresetSanitizer.validateAndSanitize(p(time: 'Auto', accent: '1,0,0,0,0,0,0,0,0,0')).$1;
      expect(a.customAccentString, b.customAccentString);
      expect(a.customAccentString.split(',').length, 10);
    });

    test('a pattern the user designed keeps its accents (padded or cut) and is reported', () {
      final shorter = PresetSanitizer.validateAndSanitize(p(accent: '1,0,0,1,0'));
      expect(shorter.$1.customAccentString, '1,0,0,1,0,0,0,0,0,0');
      expect(shorter.$2, hasLength(1));

      final longer = PresetSanitizer.validateAndSanitize(p(pathway: 'Straight Linear', accent: '1,0,0,1,0,0'));
      expect(longer.$1.customAccentString, '1,0,0,1'); // straight run: lick = 4
      expect(longer.$2, hasLength(1));
    });

    test('a matching pattern is left alone', () {
      final original = p(accent: '1,0,0,1,0,0,0,1,0,0');
      final (healed, issues) = PresetSanitizer.validateAndSanitize(original);
      expect(issues, isEmpty);
      expect(healed.customAccentString, '1,0,0,1,0,0,0,1,0,0');
    });
  });

  group('4.1 X Pattern repeats each lick, whatever the time signature', () {
    Map<String, dynamic> motifPreset({String time = 'Auto', int multiplier = 1}) => {
          'key': 'A',
          'scale': 'Minor Pentatonic',
          'tuning': 'Standard E',
          'system': 'Fret Window (4 frets)',
          'fragment': '6-1',
          'startFret': 5,
          'pathway': 'Custom Motif Builder',
          'motifString': 'L1,H1,L2', // a 3-note lick
          'direction': 'One-Way (Ascend)',
          'rhythm': 'Straight 16ths',
          'timeSignature': time,
          'patternMultiplier': multiplier,
          'endRests': 0,
        };

    test('each 3-note lick is played X times before moving on', () {
      final base = builder.buildSequenceForPreset(preset(motifPreset()));
      final x2 = builder.buildSequenceForPreset(preset(motifPreset(multiplier: 2)));
      expect(base.length % 3, 0);
      expect(x2.length, base.length * 2);
      for (int i = 0; i < base.length; i += 3) {
        final lick = base.sublist(i, i + 3);
        expect(x2.sublist(2 * i, 2 * i + 3), lick, reason: 'first play of lick ${i ~/ 3}');
        expect(x2.sublist(2 * i + 3, 2 * i + 6), lick, reason: 'repeat of lick ${i ~/ 3}');
      }
    });

    test('7/4 gives exactly the same notes as Auto (it used to repeat groups of 7)', () {
      final auto = builder.buildSequenceForPreset(preset(motifPreset(multiplier: 3)));
      final seven = builder.buildSequenceForPreset(preset(motifPreset(time: '7/4', multiplier: 3)));
      expect(seven, auto);
    });
  });

  group('4.3 custom rhythm tokens', () {
    List<String> parse(String text) => builder.parsePatternString('Custom Pattern', customRhythmOverride: text);

    test('4, 8, 16 and 32 map to quarter, eighth, sixteenth and thirty-second', () {
      expect(parse('4,8,16,32'), ['Quarter', '8th', '16th', '32nd']);
    });

    test('a trailing comma no longer adds a phantom 16th', () {
      expect(parse('16,16,8,'), ['16th', '16th', '8th']);
    });

    test('unknown tokens play as 16ths; blank text falls back to 16ths', () {
      expect(parse('3,8'), ['16th', '8th']);
      expect(parse(','), ['16th']);
    });

    test('speed and bar length use the real note values', () {
      expect(builder.notesPerSecond(120, parse('4')), closeTo(2, 1e-9));
      expect(builder.notesPerSecond(120, parse('32')), closeTo(16, 1e-9));
      expect(builder.calculateNotesPerMeasure('4/4', 'Custom Pattern', customRhythm: '4'), 4);
      expect(builder.calculateNotesPerMeasure('4/4', 'Custom Pattern', customRhythm: '32'), 32);
    });
  });

  group('4.5 speed label', () {
    test('peak is the fastest note, average is over the whole pattern', () {
      final gallop = ['8th', '16th', '16th'];
      expect(builder.notesPerSecond(120, gallop), closeTo(6, 1e-9));
      expect(builder.peakNotesPerSecond(120, gallop), closeTo(8, 1e-9));
    });

    test('peak equals average when every note is the same', () {
      expect(builder.peakNotesPerSecond(120, ['16th']), closeTo(8, 1e-9));
      expect(builder.notesPerSecond(120, ['16th']), closeTo(8, 1e-9));
      expect(builder.peakNotesPerSecond(0, ['16th']), 0);
      expect(builder.peakNotesPerSecond(120, []), 0);
    });
  });

  group('accent parsing', () {
    test('blank entries (a trailing comma) are ignored', () {
      expect(builder.parseAccentPattern('1,0,0,'), [127, 80, 80]);
      expect(builder.parseAccentPattern('1,0,0'), [127, 80, 80]);
    });
  });
}
