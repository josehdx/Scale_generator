// [atomic:stage2_scale_catalog]
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/models/preset_migrations.dart';
import 'package:tab_generator/models/preset_sanitizer.dart';
import 'package:tab_generator/models/studio_systems.dart';
import 'package:tab_generator/scale_engine.dart';
import 'package:tab_generator/utils/tab_sequence_builder.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.
//
// Stage 6: guardrails.
//   6.3  preset schema version + migrations
//   6.1  property sweeps over every key x scale x start fret x system
//   6.4  golden snapshots of the studio output (tab text + notes)
//
// Create or refresh the studio snapshots once, after reviewing them:
//   UPDATE_GOLDEN=1 flutter test test/stage6_guardrails_test.dart

LickPreset preset(Map<String, dynamic> json) => LickPreset.fromJson(Map<String, dynamic>.from(json));

Map<String, dynamic> loadBugPresetJson() {
  final List<dynamic> list = jsonDecode(File('test/fixtures/presets/E_Harmonic_Minor_Lick_bug.json').readAsStringSync()) as List<dynamic>;
  return Map<String, dynamic>.from(list.first as Map);
}

void main() {
  late ScaleEngine engine;
  late TabSequenceBuilder builder;
  setUp(() {
    engine = ScaleEngine();
    builder = TabSequenceBuilder(engine: engine);
  });

  group('6.3 preset schema version and migrations', () {
    test('every saved preset carries the current schema version', () {
      expect(PresetMigrations.currentVersion, 2);
      expect(preset({'name': 'x'}).toJson()['schemaVersion'], PresetMigrations.currentVersion);
    });

    test('toJson -> fromJson keeps every field', () {
      final LickPreset p = preset({
        'id': '42', 'name': 'round trip', 'key': 'F#', 'scale': 'Dorian', 'tuning': 'Drop D',
        'system': 'Custom Notes-Per-String', 'fragment': '5-2', 'customNps': '3,4,3,4,3,3', 'startFret': 7,
        'pathway': 'Custom Motif Builder', 'direction': 'One-Way (Ascend)', 'motifString': 'L1,H2,L3',
        'rhythm': 'Gallop (8-16-16)', 'customRhythmString': '4,8,16', 'customAccentString': '1,0,0',
        'manualTabString': '6:5', 'timeSignature': '7/8', 'tempo': 133, 'measuresPerLine': 2,
        'breakInterval': 5, 'breakLength': 2, 'endRests': 3, 'tabOutput': 'tab', 'instrumentIndex': 30,
        'patternMultiplier': 2, 'createdAt': '2026-11-18T11:28:53.024850',
      });
      expect(preset(p.toJson()).toJson(), p.toJson());
    });

    test('a preset without a version counts as version 1', () {
      expect(PresetMigrations.versionOf({}), 1);
      expect(PresetMigrations.versionOf({'schemaVersion': 'x'}), 1);
      expect(PresetMigrations.versionOf({'schemaVersion': 0}), 1);
      expect(PresetMigrations.versionOf({'schemaVersion': 2}), 2);
    });

    test('1 -> 2: legacy system and rhythm names are upgraded', () {
      final Map<String, dynamic> old = {'system': 'Box Position / CAGED', 'rhythm': '16th', 'tempo': 100};
      final Map<String, dynamic> migrated = PresetMigrations.migrate(old);
      expect(migrated['system'], StudioSystems.fretWindow);
      expect(migrated['rhythm'], 'Straight 16ths');
      expect(migrated['tempo'], 100);
      expect(migrated['schemaVersion'], 2);
      expect(old['system'], 'Box Position / CAGED'); // the input is not modified
    });

    test('migrating twice changes nothing', () {
      final once = PresetMigrations.migrate({'system': 'Box Position / CAGED'});
      expect(PresetMigrations.migrate(once), once);
    });

    test('a preset from a NEWER app is left alone (no downgrade, unknown fields kept)', () {
      final Map<String, dynamic> future = {'schemaVersion': 99, 'system': 'Box Position / CAGED', 'brandNew': 1};
      final out = PresetMigrations.migrate(future);
      expect(out, future);
      expect(out['schemaVersion'], 99);
    });

    test('old and new files open as the same preset', () {
      final LickPreset oldFile = preset({'system': 'Box Position / CAGED', 'rhythm': '16th', 'key': 'A'});
      final LickPreset newFile = preset({'system': StudioSystems.fretWindow, 'rhythm': 'Straight 16ths', 'key': 'A', 'schemaVersion': 2});
      expect(oldFile.system, newFile.system);
      expect(oldFile.rhythm, newFile.rhythm);
    });
  });

  group('regression: the saved preset "E Harmonic Minor Lick bug"', () {
    test('loads with the values that were saved', () {
      final p = preset(loadBugPresetJson());
      expect(p.name, 'E Harmonic Minor Lick bug');
      expect(p.system, 'Custom Notes-Per-String');
      expect(p.customNps, '3,3,4,3,4,3');
      expect(p.timeSignature, '7/4');
      expect(p.endRests, 6);
    });

    test('generates the 20 NPS notes followed by 6 end rests', () {
      final seq = builder.buildSequenceForPreset(preset(loadBugPresetJson()));
      expect(seq.sublist(0, 20).map((n) => [n[0], n[1]]).toList(), [
        [6, 12], [6, 14], [6, 15], [5, 12], [5, 14], [5, 15], [5, 18],
        [4, 14], [4, 16], [4, 17], [3, 14], [3, 16], [3, 17], [3, 20],
        [2, 17], [2, 19], [2, 20], [1, 17], [1, 19], [1, 20],
      ]);
      expect(seq.length, 26);
      expect(seq.sublist(20).every((n) => n[0] == -1), isTrue);
    });

    test('the tab text is exactly what the app showed when it was saved', () {
      final json = loadBugPresetJson();
      final p = preset(json);
      final tab = builder.renderTab(p, builder.buildSequenceForPreset(p));
      expect(tab, json['tabOutput']);
    });

    test('its stale 7-value accent pattern is healed to the lick length (4) on load', () {
      final (healed, issues) = PresetSanitizer.validateAndSanitize(preset(loadBugPresetJson()));
      expect(healed.customAccentString, '1,0,0,0');
      expect(issues, isEmpty);
    });
  });

  group('6.1 property sweeps (every key x scale x start fret 0, 5, 10, 15, 20)', () {
    Map<String, dynamic> base(String system, String key, String scale, int startFret, {String fragment = '6-1'}) => {
          'key': key, 'scale': scale, 'tuning': 'Standard E', 'system': system, 'fragment': fragment,
          'customNps': '3,4,3,4,3,3', 'startFret': startFret, 'pathway': 'Straight Linear',
          'direction': 'One-Way (Ascend)', 'rhythm': 'Straight 16ths', 'endRests': 0,
        };

    void checkRuns(String system, {String Function(int string)? fragmentFor, List<int> strings = const [0]}) {
      int runs = 0;
      for (final String key in engine.noteMap.keys) {
        for (final String scale in engine.scaleFormulas.keys) {
          final Set<int> pcs = engine.scaleFormulas[scale]!.map((s) => (engine.noteMap[key]! + s) % 12).toSet();
          for (final int startFret in [0, 5, 10, 15, 20]) {
            for (final int s in strings) {
              final LickPreset p = preset(base(system, key, scale, startFret, fragment: fragmentFor?.call(s) ?? '6-1'));
              final seq = builder.buildSequenceForPreset(p);
              final again = builder.buildSequenceForPreset(p);
              expect(again, seq, reason: 'not deterministic: $system $key $scale @$startFret');
              for (final n in seq) {
                expect(n[0], inInclusiveRange(1, 6), reason: '$system $key $scale @$startFret string');
                expect(n[1], inInclusiveRange(0, 24), reason: '$system $key $scale @$startFret fret');
                final int pitch = engine.openStrings[n[0]]! + n[1];
                expect(pcs.contains(pitch % 12), isTrue, reason: '$system $key $scale @$startFret note ${n[0]}:${n[1]} is not in the scale');
              }
              runs++;
            }
          }
        }
      }
      expect(runs, 12 * engine.scaleFormulas.length * 5 * strings.length);
    }

    test('fret window: only scale notes, real strings and frets, deterministic', () => checkRuns(StudioSystems.fretWindow));
    test('3NPS: only scale notes, real strings and frets, deterministic', () => checkRuns(StudioSystems.threeNps));
    test('custom NPS: only scale notes, real strings and frets, deterministic', () => checkRuns(StudioSystems.customNps));
    test('single string (all 6 strings): only scale notes, real frets, deterministic',
        () => checkRuns(StudioSystems.singleString, fragmentFor: (s) => '$s', strings: [1, 2, 3, 4, 5, 6]));
  });

  group('6.4 studio snapshots (notes + tab text)', () {
    final Map<String, Map<String, dynamic>> cases = {
      'bug_preset_E_harmonic_minor_custom_nps': loadBugPresetJsonLazy(),
      'three_nps_A_natural_minor': {
        'key': 'A', 'scale': 'Natural Minor', 'system': '3-Note-Per-String (3NPS)', 'fragment': '6-1', 'startFret': 5,
        'pathway': 'Straight Linear', 'direction': 'One-Way (Ascend)', 'rhythm': 'Straight 16ths', 'tempo': 120,
      },
      'fret_window_pentatonic_round_trip': {
        'key': 'A', 'scale': 'Minor Pentatonic', 'system': 'Fret Window (4 frets)', 'fragment': '6-1', 'startFret': 5,
        'pathway': 'Straight Linear', 'direction': 'Ascend -> Descend', 'rhythm': 'Straight 8ths', 'tempo': 100,
      },
      'motif_x_pattern_2': {
        'key': 'A', 'scale': 'Minor Pentatonic', 'system': 'Fret Window (4 frets)', 'fragment': '6-1', 'startFret': 5,
        'pathway': 'Custom Motif Builder', 'motifString': 'L1,H1,L2', 'direction': 'One-Way (Ascend)',
        'patternMultiplier': 2, 'rhythm': 'Straight 16ths', 'tempo': 90,
      },
      'indices_gallop_7_8': {
        'key': 'D', 'scale': 'Dorian', 'system': '3-Note-Per-String (3NPS)', 'fragment': '6-1', 'startFret': 3,
        'pathway': 'Custom Sequence (Indices)', 'motifString': '1,3,5,3', 'direction': 'One-Way (Ascend)',
        'rhythm': 'Gallop (8-16-16)', 'timeSignature': '7/8', 'measuresPerLine': 2, 'tempo': 110,
      },
      'triplet_pathway': {
        'key': 'G', 'scale': 'Major (Ionian)', 'system': '3-Note-Per-String (3NPS)', 'fragment': '6-1', 'startFret': 2,
        'pathway': '3-Step Triplet', 'direction': 'One-Way (Ascend)', 'rhythm': 'Straight 8ths', 'tempo': 80,
      },
      'single_string_E': {
        'key': 'A', 'scale': 'Minor Pentatonic', 'system': 'Single String Horizontal', 'fragment': '6', 'startFret': 5,
        'pathway': 'Straight Linear', 'direction': 'One-Way (Ascend)', 'rhythm': 'Straight 16ths', 'tempo': 120,
      },
      'manual_entry': {
        'system': 'Manual Entry', 'manualTabString': '6:5, 6:8, 5:5, 5:7', 'rhythm': 'Straight 16ths', 'tempo': 120,
      },
      'custom_rhythm_quarter_to_32nd': {
        'key': 'E', 'scale': 'Blues Scale', 'system': 'Fret Window (4 frets)', 'fragment': '6-1', 'startFret': 12,
        'pathway': 'Straight Linear', 'direction': 'One-Way (Ascend)', 'rhythm': 'Custom Pattern',
        'customRhythmString': '4,8,16,32', 'tempo': 70, 'endRests': 2,
      },
      'descending_one_way': {
        'key': 'C', 'scale': 'Major Pentatonic', 'system': 'Fret Window (4 frets)', 'fragment': '1-6', 'startFret': 7,
        'pathway': 'Straight Linear', 'direction': 'One-Way (Descend)', 'rhythm': 'Straight 16ths', 'tempo': 140,
      },
    };

    Map<String, dynamic> snapshot(Map<String, dynamic> json) {
      final LickPreset p = preset(json);
      final seq = builder.buildSequenceForPreset(p);
      return {
        'notes': seq.map((n) => '${n[0]}:${n[1]}').join(' '),
        'tab': builder.renderTab(p, seq).split('\n'),
      };
    }

    final File golden = File('test/fixtures/studio_goldens.json');

    for (final String name in cases.keys) {
      test('snapshot: $name', () {
        final Map<String, dynamic> actual = snapshot(cases[name]!);

        // Basic sanity that holds whatever the golden says.
        final List<String> tab = (actual['tab'] as List<String>);
        final List<String> grid = tab.where((l) => RegExp(r'^[eBGDAE]\|').hasMatch(l)).toList();
        expect(grid.length % 6, 0, reason: 'tab rows come in groups of 6 strings');
        for (int i = 0; i < grid.length; i += 6) {
          final Set<int> widths = grid.sublist(i, i + 6).map((l) => l.length).toSet();
          expect(widths.length, 1, reason: '$name: the 6 string lines must be equally long');
          expect(grid[i].endsWith('|'), isTrue);
        }

        if (Platform.environment['UPDATE_GOLDEN'] == '1') {
          final Map<String, dynamic> all = golden.existsSync()
              ? Map<String, dynamic>.from(jsonDecode(golden.readAsStringSync()) as Map)
              : <String, dynamic>{};
          all[name] = actual;
          final sorted = Map<String, dynamic>.fromEntries(all.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
          golden.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(sorted));
          return;
        }
        if (!golden.existsSync()) {
          markTestSkipped('no studio golden yet; run UPDATE_GOLDEN=1 flutter test test/stage6_guardrails_test.dart after reviewing');
          return;
        }
        final Map<String, dynamic> all = Map<String, dynamic>.from(jsonDecode(golden.readAsStringSync()) as Map);
        expect(all.containsKey(name), isTrue, reason: 'no snapshot for "$name"; run with UPDATE_GOLDEN=1');
        expect(const JsonEncoder.withIndent('  ').convert(actual), const JsonEncoder.withIndent('  ').convert(all[name]));
      });
    }
  });
}

/// Loaded when the group is declared (the group body runs before any test).
Map<String, dynamic> loadBugPresetJsonLazy() => loadBugPresetJson();
