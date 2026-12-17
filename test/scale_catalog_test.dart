// [atomic:ui_honesty_stage1_of_4]
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/models/scale_catalog.dart';
import 'package:tab_generator/models/studio_systems.dart';
import 'package:tab_generator/scale_engine.dart';
import 'package:tab_generator/utils/tab_sequence_builder.dart';

void main() {
  group('ScaleCatalog integrity and backward compatibility', () {
    test('preserves all 11 original scale names and exact interval formulas', () {
      const Map<String, List<int>> legacy = {
        'Minor Pentatonic': [0, 3, 5, 7, 10],
        'Major Pentatonic': [0, 2, 4, 7, 9],
        'Blues Scale': [0, 3, 5, 6, 7, 10],
        'Natural Minor': [0, 2, 3, 5, 7, 8, 10],
        'Major (Ionian)': [0, 2, 4, 5, 7, 9, 11],
        'Harmonic Minor': [0, 2, 3, 5, 7, 8, 11],
        'Melodic Minor': [0, 2, 3, 5, 7, 9, 11],
        'Harmonic Major': [0, 2, 4, 5, 7, 8, 11],
        'Phrygian Dominant': [0, 1, 4, 5, 7, 8, 10],
        'Dorian': [0, 2, 3, 5, 7, 9, 10],
        'Mixolydian': [0, 2, 4, 5, 7, 9, 10],
      };

      final engine = ScaleEngine();
      for (final entry in legacy.entries) {
        expect(engine.scaleFormulas[entry.key], equals(entry.value), reason: entry.key);
      }
    });

    test('all 48 scales & arpeggios across 6 categories have unique names and max step <= 4', () {
      expect(ScaleCatalog.categories.length, 6);
      expect(ScaleCatalog.allScales.length, 48);
      expect(ScaleCatalog.arpeggioNames.length, 6);

      final Set<String> seen = {};
      for (final ScaleDefinition s in ScaleCatalog.allScales) {
        expect(seen.add(s.name), isTrue, reason: 'duplicate scale: ${s.name}');
        expect(s.intervals, isNotEmpty);
        expect(s.intervals.first, 0, reason: '${s.name} must start on root 0');
        for (int i = 0; i < s.intervals.length; i++) {
          expect(s.intervals[i], inInclusiveRange(0, 11));
          if (i > 0) {
            final int step = s.intervals[i] - s.intervals[i - 1];
            expect(step, greaterThan(0), reason: '${s.name} strictly ascending');
            expect(step, lessThanOrEqualTo(4), reason: '${s.name} fits every 4-fret window');
          }
        }
        final int wrapStep = 12 - s.intervals.last;
        expect(wrapStep, lessThanOrEqualTo(4), reason: '${s.name} wrap step fits every 4-fret window');
        expect(ScaleCatalog.categoryOf(s.name), s.category);
        expect(ScaleCatalog.byName(s.name), isNotNull);
        expect(ScaleCatalog.isArpeggio(s.name), s.category == ScaleCatalog.seventhArpeggios);
      }
    });

    test('TabSequenceBuilder tracks asymmetric Low/High motif bounds and active fret zones', () {
      final builder = TabSequenceBuilder(engine: ScaleEngine());
      // Custom NPS: string 1..6 = 4,2,4,2,4,2; on strings 6..5, string 6 (Low) = 2, string 5 (High) = 4.
      final preset = LickPreset.fromJson({
        'key': 'E',
        'scale': 'Harmonic Minor',
        'system': StudioSystems.customNps,
        'fragment': '6-5',
        'customNps': '4,2,4,2,4,2',
        'startFret': 0,
        'pathway': 'Custom Motif Builder',
        'motifString': 'L1,H1',
      });

      final info = builder.analyzeMotif(preset)!;
      expect(info.maxNotes, 4);
      expect(info.maxLowNotes, 2);
      expect(info.maxHighNotes, 4);

      builder.buildSequenceForPreset(preset);
      expect(builder.lastActiveBoxFrets.keys.toSet(), {5, 6});
      expect(builder.lastActiveBoxFrets[6]!.length, 2);
      expect(builder.lastActiveBoxFrets[5]!.length, 4);
    });
  });
}
