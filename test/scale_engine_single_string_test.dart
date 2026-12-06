import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/scale_engine.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.
//
// Regression test for the preset "horizontal bug" (C, Minor Pentatonic,
// Single String Horizontal, string 1, start fret 0). Its saved tabOutput
// shows only frets 1,3,6,8,11,13,15 -- the scale stops dead after 15 frets
// instead of continuing to the end of the neck.

void main() {
  late ScaleEngine engine;
  setUp(() => engine = ScaleEngine());

  group('getScaleNotesSingleString searches the whole neck (fret 24), not just 15 frets past start', () {
    test('the exact reported case: C Minor Pentatonic, string 1, start fret 0', () {
      final frets = engine.getScaleNotesSingleString('C', 'Minor Pentatonic', 0, 1)[1]!;
      // Before the fix this was exactly [1, 3, 6, 8, 11, 13, 15] (matches the
      // saved tabOutput byte for byte) and stopped there.
      expect(frets, [1, 3, 6, 8, 11, 13, 15, 18, 20, 23]);
    });

    test('starting higher up the neck still reaches fret 24', () {
      final frets = engine.getScaleNotesSingleString('C', 'Minor Pentatonic', 10, 1)[1]!;
      expect(frets.last, lessThanOrEqualTo(24));
      expect(frets.any((f) => f > 20), isTrue, reason: 'should not stop at startFret+15=25 worth of frets early');
    });

    test('starting at fret 24 returns at most the single note at fret 24', () {
      final frets = engine.getScaleNotesSingleString('C', 'Minor Pentatonic', 24, 1)[1]!;
      expect(frets.every((f) => f == 24), isTrue);
    });

    /// Independently recomputes the correct answer by brute force (every fret
    /// 0..24 whose pitch class is in the scale), so this does not rely on any
    /// assumption about how far a "typical" scale reaches -- it checks the
    /// function against its own specification: every matching fret from
    /// [startFret] to 24, nothing more, nothing missing.
    List<int> expectedFrets(ScaleEngine e, String key, String scale, int startFret, int string) {
      final int rootPc = e.noteMap[key] ?? 0;
      final Set<int> scalePcs = (e.scaleFormulas[scale] ?? []).map((step) => (rootPc + step) % 12).toSet();
      final int openMidi = e.openStrings[string]!;
      return [for (int f = startFret; f <= 24; f++) if (scalePcs.contains((openMidi + f) % 12)) f];
    }

    test('matches an independent brute-force search to fret 24, for every key x scale x string x start fret', () {
      int checked = 0;
      for (final String key in engine.noteMap.keys) {
        for (final String scale in engine.scaleFormulas.keys) {
          for (int s = 1; s <= 6; s++) {
            for (final int startFret in [0, 1, 7, 15, 20, 24]) {
              final List<int> actual = engine.getScaleNotesSingleString(key, scale, startFret, s)[s]!;
              final List<int> expected = expectedFrets(engine, key, scale, startFret, s);
              expect(actual, expected, reason: '$key $scale string $s @fret $startFret');
              checked++;
            }
          }
        }
      }
      expect(checked, 12 * engine.scaleFormulas.length * 6 * 6);
    });

    test('every scale with at least one match in the first octave now reaches well past fret 15', () {
      // A real-world sanity check (not a universal law): every scale this app
      // ships has multiple scale tones, so for any key/string where the scale
      // appears at all, it reappears an octave higher too, and the old
      // startFret+15 cap cut that second octave off for anything starting below
      // fret 10 or so. Confirm this actually changed for every scale we ship.
      for (final String key in engine.noteMap.keys) {
        for (final String scale in engine.scaleFormulas.keys) {
          final List<int> frets = engine.getScaleNotesSingleString(key, scale, 0, 1)[1]!;
          if (frets.isEmpty) continue;
          expect(frets.last, greaterThan(15), reason: '$key $scale string 1 did not reach past the old 15-fret cap');
        }
      }
    });
  });
}
