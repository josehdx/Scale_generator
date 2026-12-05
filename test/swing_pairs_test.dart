import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/gp_beat.dart';
import 'package:tab_generator/services/gpx_parser_service.dart';

import 'support/gpif_fixture.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.
//
// Triplet feel ("Triplet8th", as in test_agent/benchmark.gp): only a PAIR of
// eighths swings (2/3 + 1/3 of the beat). Any other beat keeps its written
// length. The ground truth exported from Guitar Pro for benchmark.gp showed
// the old behaviour (swing on every eighth) put 97 notes 85-170 ms off.

const String swingFeel = '<TripletFeel>Triplet8th</TripletFeel>';
const FxNote n = FxNote(0, 0);

FxBeat note(String rhythm) => FxBeat(rhythm, const [n]);
FxBeat rest(String rhythm) => FxBeat(rhythm);

List<GpBeat> beatsOf(List<FxBeat> beats, {bool swing = true}) {
  final xml = buildGpif(bars: [FxBar(beats, masterExtra: swing ? swingFeel : '')]);
  return GpxParserService.parseGpifXml(xml).tracks.first.beats;
}

/// Start of every beat in quarter notes, from the (swung) durations.
List<double> startsOf(List<GpBeat> beats) {
  final List<double> out = [];
  double t = 0;
  for (final GpBeat b in beats) {
    out.add(t);
    t += b.duration;
  }
  return out;
}

double total(List<GpBeat> beats) => beats.fold(0.0, (double a, GpBeat b) => a + b.duration);

void expectNear(List<double> actual, List<double> expected) {
  expect(actual.length, expected.length);
  for (int i = 0; i < expected.length; i++) {
    expect(actual[i], closeTo(expected[i], 1e-6), reason: 'index $i');
  }
}

void main() {
  group('a pair of eighths swings', () {
    test('on-beat eighth is 2/3, off-beat eighth is 1/3', () {
      final beats = beatsOf([note('e'), note('e'), note('e'), note('e'), note('e'), note('e'), note('e'), note('e')]);
      expect(beats.length, 8);
      for (int i = 0; i < 8; i += 2) {
        expect(beats[i].duration, closeTo(2 / 3, 1e-6));
        expect(beats[i + 1].duration, closeTo(1 / 3, 1e-6));
      }
      expect(beats[0].unswungDuration, closeTo(0.5, 1e-6));
      expect(total(beats), closeTo(4.0, 1e-6));
    });

    test('a rest counts as half of a pair', () {
      final beats = beatsOf([rest('e'), note('e'), note('q'), note('h')]);
      expect(beats[0].duration, closeTo(2 / 3, 1e-6));
      expect(beats[1].duration, closeTo(1 / 3, 1e-6));
      expect(total(beats), closeTo(4.0, 1e-6));
    });

    test('without triplet feel nothing swings', () {
      final beats = beatsOf([note('e'), note('e'), note('q'), note('h')], swing: false);
      expectNear(beats.map((b) => b.duration).toList(), [0.5, 0.5, 1, 2]);
    });
  });

  group('beats that are not a pair keep their written length', () {
    test('an eighth followed by two 16ths is not swung', () {
      final beats = beatsOf([note('e'), note('s'), note('s'), note('q'), note('h')]);
      expectNear(beats.map((b) => b.duration).toList(), [0.5, 0.25, 0.25, 1, 2]);
    });

    test('an eighth followed by a quarter is not swung', () {
      final beats = beatsOf([note('e'), note('q'), note('e'), note('h')]);
      // e @0 (next beat is a quarter): written. q @0.5. e @1.5 is off-beat: written.
      expectNear(beats.map((b) => b.duration).toList(), [0.5, 1, 0.5, 2]);
    });

    test('a lone off-beat eighth after a 16th pair stays written', () {
      final beats = beatsOf([note('s'), note('s'), note('e'), note('q'), note('h')]);
      expectNear(beats.map((b) => b.duration).toList(), [0.25, 0.25, 0.5, 1, 2]);
    });
  });

  group('regression: the bar of benchmark.gp that drifted (bar 82)', () {
    // Written: e, s, s, rest e, s, s, rest e, e, e, e  (sums to 4 quarters)
    final List<FxBeat> bar82 = [
      note('e'), note('s'), note('s'),
      rest('e'), note('s'), note('s'),
      rest('e'), note('e'),
      note('e'), note('e'),
    ];

    test('beats start where Guitar Pro puts them', () {
      final starts = startsOf(beatsOf(bar82));
      // Only the two real eighth pairs swing (rest+52 at beat 2, 50+47 at beat 3).
      expectNear(starts, [0, 0.5, 0.75, 1, 1.5, 1.75, 2, 2 + 2 / 3, 3, 3 + 2 / 3]);
    });

    test('the bar adds up to exactly 4 quarters, so nothing spills into the next bar', () {
      expect(total(beatsOf(bar82)), closeTo(4.0, 1e-6));
    });

    test('the note on beat 3 starts exactly on beat 3', () {
      final starts = startsOf(beatsOf(bar82));
      expect(starts[8], closeTo(3.0, 1e-6)); // 166890.5 ms in the benchmark at 119 BPM
    });
  });

  test('every swung bar still adds up to its length (no spill into the next bar)', () {
    final List<List<FxBeat>> bars = [
      [note('e'), note('e'), note('e'), note('e'), note('e'), note('e'), note('e'), note('e')],
      [note('e'), note('s'), note('s'), note('e'), note('e'), note('q'), note('q')],
      // 3 quarters written; the parser pads the bar to 4 with a rest.
      [note('s'), note('s'), note('e'), note('e'), note('e'), note('e'), note('e')],
    ];
    for (int i = 0; i < bars.length; i++) {
      expect(total(beatsOf(bars[i])), closeTo(4.0, 1e-6), reason: 'bar $i');
    }
  });
}
