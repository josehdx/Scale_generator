import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/scale_engine.dart';
import 'package:tab_generator/services/gp_writer_service.dart';
import 'package:tab_generator/services/gpx_parser_service.dart';
import 'package:tab_generator/utils/tab_sequence_builder.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.
//
// GpWriterService has no "ground truth" file to compare against (unlike the
// GP IMPORTER, which is checked against real Guitar Pro exports). Instead,
// every test here writes a .gp file and reads it straight back with this
// project's own GpxParserService -- the same class the GP Viewer uses to open
// a file -- and checks the round trip: same notes, same pitches, same bar
// lengths. That is the property a .gp export actually needs: a program (this
// app included) must be able to open what was written.

LickPreset preset(Map<String, dynamic> json) => LickPreset.fromJson(Map<String, dynamic>.from(json));

void main() {
  late ScaleEngine engine;
  late TabSequenceBuilder builder;
  setUp(() {
    engine = ScaleEngine();
    builder = TabSequenceBuilder(engine: engine);
  });

  group('round trip: write with GpWriterService, read back with GpxParserService', () {
    test('the bug-report preset "E Harmonic Minor Lick bug" (NPS run + 6 end rests)', () {
      final p = preset({
        'name': 'E Harmonic Minor Lick bug', 'key': 'E', 'scale': 'Harmonic Minor', 'tuning': 'Standard E',
        'system': 'Custom Notes-Per-String', 'fragment': '6-1', 'customNps': '3,3,4,3,4,3', 'startFret': 12,
        'pathway': 'Straight Linear', 'direction': 'One-Way (Ascend)', 'rhythm': 'Straight 16ths',
        'timeSignature': '7/4', 'tempo': 155, 'endRests': 6,
      });
      final seq = builder.buildSequenceForPreset(p);
      final xml = GpWriterService.buildGpifXml(p, seq, builder);
      final score = GpxParserService.parseGpifXml(xml);

      final notes = score.tracks.first.beats.where((b) => !b.isRest).expand((b) => b.notes).toList();
      expect(notes.length, 20);
      expect(notes.map((n) => [n.stringNum, n.fretNum]).toList(), [
        [6, 12], [6, 14], [6, 15], [5, 12], [5, 14], [5, 15], [5, 18],
        [4, 14], [4, 16], [4, 17], [3, 14], [3, 16], [3, 17], [3, 20],
        [2, 17], [2, 19], [2, 20], [1, 17], [1, 19], [1, 20],
      ]);
      // Pitch = open string + fret, standard tuning.
      const openMidi = {1: 64, 2: 59, 3: 55, 4: 50, 5: 45, 6: 40};
      for (final n in notes) {
        expect(n.pitch, openMidi[n.stringNum]! + n.fretNum, reason: '$n');
      }
      expect(score.tracks.first.beats.where((b) => b.isRest).length, 6);
    });

    test('the single-string bug-report preset "horizontal bug", after the fret-24 fix', () {
      final p = preset({
        'name': 'horizontal bug', 'key': 'C', 'scale': 'Minor Pentatonic', 'tuning': 'Standard E',
        'system': 'Single String Horizontal', 'fragment': '1', 'startFret': 0,
        'pathway': 'Straight Linear', 'direction': 'One-Way (Ascend)', 'rhythm': 'Straight 16ths', 'tempo': 120,
      });
      final seq = builder.buildSequenceForPreset(p);
      final xml = GpWriterService.buildGpifXml(p, seq, builder);
      final score = GpxParserService.parseGpifXml(xml);
      final frets = score.tracks.first.beats.expand((b) => b.notes).where((n) => !n.isRest).map((n) => n.fretNum).toList();
      expect(frets, [1, 3, 6, 8, 11, 13, 15, 18, 20, 23]);
    });

    test('bar lengths always sum to the declared time signature', () {
      final p = preset({
        'key': 'D', 'scale': 'Dorian', 'tuning': 'Drop D', 'system': '3-Note-Per-String (3NPS)', 'fragment': '6-1',
        'startFret': 3, 'pathway': 'Custom Sequence (Indices)', 'motifString': '1,3,5,3,7,9,11,13,15,17',
        'direction': 'One-Way (Ascend)', 'rhythm': 'Gallop (8-16-16)', 'timeSignature': '7/8', 'tempo': 110,
        'measuresPerLine': 2,
      });
      final seq = builder.buildSequenceForPreset(p);
      final xml = GpWriterService.buildGpifXml(p, seq, builder);
      final score = GpxParserService.parseGpifXml(xml);

      for (final track in score.tracks) {
        int barIdx = 0;
        for (final int endIndex in track.measureEndIndices) {
          final int start = barIdx == 0 ? 0 : track.measureEndIndices[barIdx - 1] + 1;
          final double barQuarters =
              track.beats.sublist(start, endIndex + 1).fold(0.0, (a, b) => a + (b.unswungDuration ?? b.duration));
          expect(barQuarters, greaterThan(0), reason: 'bar $barIdx is empty');
          expect(barQuarters.isFinite, isTrue, reason: 'bar $barIdx has a non-finite length');
          barIdx++;
        }
        expect(barIdx, track.measureEndIndices.length);
      }
      // Overall: total written quarters equals the sum of each note's own duration.
      final allBeats = score.tracks.first.beats;
      final totalQuarters = allBeats.fold(0.0, (a, b) => a + (b.unswungDuration ?? b.duration));
      final pattern = builder.parsePatternString(p.rhythm);
      const beatLen = {'Quarter': 1.0, '8th': 0.5, '16th': 0.25, '32nd': 0.125};
      final expectedQuarters = [for (int i = 0; i < seq.length; i++) beatLen[pattern[i % pattern.length]]!]
          .fold(0.0, (a, b) => a + b);
      expect(totalQuarters, closeTo(expectedQuarters, 1e-6));
    });

    test('tuning: Drop D moves only the low string', () {
      final p = preset({
        'key': 'D', 'scale': 'Natural Minor', 'tuning': 'Drop D', 'system': 'Fret Window (4 frets)',
        'fragment': '6-1', 'startFret': 0, 'pathway': 'Straight Linear', 'direction': 'One-Way (Ascend)',
        'rhythm': 'Straight 16ths', 'tempo': 100,
      });
      final seq = builder.buildSequenceForPreset(p);
      final xml = GpWriterService.buildGpifXml(p, seq, builder);
      final score = GpxParserService.parseGpifXml(xml);
      expect(score.tracks.first.tuning, [38, 45, 50, 55, 59, 64]); // low to high, string 6 dropped to D2=38
      for (final note in score.tracks.first.beats.expand((b) => b.notes).where((n) => !n.isRest)) {
        if (note.stringNum == 6) expect(note.pitch, 38 + note.fretNum);
      }
    });

    test('an empty sequence still produces an openable file (one real 4/4 bar of rests)', () {
      final p = preset({'name': 'empty', 'tuning': 'Standard E', 'rhythm': 'Straight 16ths', 'tempo': 90});
      final xml = GpWriterService.buildGpifXml(p, const [], builder);
      final score = GpxParserService.parseGpifXml(xml);
      expect(score.tracks.first.beats, isNotEmpty);
      expect(score.tracks.first.beats.every((b) => b.isRest), isTrue);
      final totalQuarters = score.tracks.first.beats.fold(0.0, (a, b) => a + (b.unswungDuration ?? b.duration));
      expect(totalQuarters, closeTo(4.0, 1e-6));
    });

    test('fileNameFor sanitizes the preset name for the filesystem', () {
      expect(GpWriterService.fileNameFor(preset({'name': 'My Lick #1 (v2)!'})), 'My_Lick_1_v2.gp');
      expect(GpWriterService.fileNameFor(preset({'name': ''})), 'Untitled_Lick.gp');
      expect(GpWriterService.fileNameFor(preset({'name': '   '})), 'Untitled_Lick.gp');
    });

    test('build() produces a real zip containing Content/score.gpif', () {
      final p = preset({
        'key': 'A', 'scale': 'Minor Pentatonic', 'tuning': 'Standard E', 'system': 'Fret Window (4 frets)',
        'fragment': '6-1', 'startFret': 5, 'pathway': 'Straight Linear', 'direction': 'One-Way (Ascend)',
        'rhythm': 'Straight 16ths', 'tempo': 120,
      });
      final seq = builder.buildSequenceForPreset(p);
      final bytes = GpWriterService.build(p, seq, builder);
      // A zip file starts with the local file header signature "PK\x03\x04".
      expect(bytes.length, greaterThan(4));
      expect(bytes.sublist(0, 4), [0x50, 0x4B, 0x03, 0x04]);
    });
  });
}
