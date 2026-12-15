// [atomic:stage3_motif_trainer_tests]
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/scale_engine.dart';
import 'package:tab_generator/utils/tab_sequence_builder.dart';

LickPreset _bugPreset({
  String direction = 'Ascend -> Descend',
  String fragment = '6-1',
  String motifString = 'L2,L1,L2,H1,H2,H1,L2,L1,L2,L1',
  String pathway = 'Custom Motif Builder',
  int endRests = 0,
}) {
  return LickPreset(
    id: 'test-1',
    name: 'bug',
    key: 'C',
    scale: 'Minor Pentatonic',
    tuning: 'Standard E',
    system: 'Fret Window (4 frets)',
    fragment: fragment,
    customNps: '3,4,3,4,3,3',
    startFret: 8,
    pathway: pathway,
    direction: direction,
    motifString: motifString,
    rhythm: 'Straight 16ths',
    customRhythmString: '16,16,8',
    customAccentString: '1,0,0,0,0,0,0,0,0,0',
    manualTabString: '6:5, 6:8, 5:5, 5:7',
    timeSignature: 'Auto',
    tempo: 60,
    measuresPerLine: 1,
    breakInterval: 0,
    breakLength: 0,
    endRests: endRests,
    tabOutput: '',
    instrumentIndex: 27,
    patternMultiplier: 1,
    createdAt: DateTime(2026, 12, 15),
  );
}

void main() {
  group('Custom Motif return-trip symmetry', () {
    test('bug.json preset matches identical fret patterns on every return bar', () {
      final builder = TabSequenceBuilder(engine: ScaleEngine());
      final seq = builder.buildSequenceForPreset(_bugPreset());

      // 5 ascending pairs + 5 descending pairs, 10 notes each = 100 notes
      expect(seq.length, 100);

      for (int bar = 0; bar < 5; bar++) {
        final outbound = seq.sublist(bar * 10, (bar + 1) * 10);
        final mirrorBar = 9 - bar;
        final inbound = seq.sublist(mirrorBar * 10, (mirrorBar + 1) * 10);
        expect(inbound, equals(outbound), reason: 'Bar ${mirrorBar + 1} should match Bar ${bar + 1}');
      }

      // Specifically confirm Bar 6 (return start) stays on B/e with zero bleed onto G
      final bar5 = seq.sublist(40, 50);
      final bar6 = seq.sublist(50, 60);
      expect(bar6, equals(bar5));
      expect(bar6.every((n) => n[0] == 1 || n[0] == 2), isTrue);
    });

    test('non-palindromic motif preserves exact pattern in Descend -> Ascend', () {
      final builder = TabSequenceBuilder(engine: ScaleEngine());
      final preset = _bugPreset(
        direction: 'Descend -> Ascend',
        fragment: '1-6',
        motifString: 'L1,L2,H1,H2',
      );
      final seq = builder.buildSequenceForPreset(preset);

      // 5 descending pairs + 5 ascending pairs, 4 notes each = 40 notes
      expect(seq.length, 40);
      for (int bar = 0; bar < 5; bar++) {
        final outbound = seq.sublist(bar * 4, (bar + 1) * 4);
        final mirrorBar = 9 - bar;
        final inbound = seq.sublist(mirrorBar * 4, (mirrorBar + 1) * 4);
        expect(inbound, equals(outbound));
      }
    });
  });

  group('Note-by-Note Trainer maxNotes slicing', () {
    test('steps 1..N through a 10-note motif while preserving loop gap endRests', () {
      final builder = TabSequenceBuilder(engine: ScaleEngine());
      final preset = _bugPreset(endRests: 2);
      final fullNoRests = builder.buildSequenceForPreset(preset.copyWith(endRests: 0));

      for (int k = 1; k <= 10; k++) {
        final sliced = builder.buildSequenceForPreset(preset, maxNotes: k);
        expect(sliced.length, k + 2);
        expect(sliced.sublist(0, k), equals(fullNoRests.sublist(0, k)));
        expect(sliced.sublist(k), equals([[-1, -1], [-1, -1]]));
      }
    });

    test('works on non-motif scale pathways such as Straight Linear', () {
      final builder = TabSequenceBuilder(engine: ScaleEngine());
      final preset = _bugPreset(pathway: 'Straight Linear', direction: 'One-Way (Ascend)');
      final full = builder.buildSequenceForPreset(preset);
      final sliced = builder.buildSequenceForPreset(preset, maxNotes: 5);

      expect(full.length, greaterThan(5));
      expect(sliced, equals(full.sublist(0, 5)));
    });
  });
}
