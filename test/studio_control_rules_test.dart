// [atomic:policy_exclusions_stage2]
// [atomic:extra_scales_and_greyout_rules]
// [atomic:stage1_context_disabled_controls_test_fix]
// [atomic:stage1_context_disabled_controls]
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/models/param_ranges.dart';
import 'package:tab_generator/models/scale_catalog.dart';
import 'package:tab_generator/models/studio_systems.dart';
import 'package:tab_generator/screens/saved_presets_screen.dart';
import 'package:tab_generator/utils/accent_grouping.dart';
import 'package:tab_generator/utils/direction_rules.dart';
import 'package:tab_generator/utils/studio_control_rules.dart';
import 'package:tab_generator/widgets/playback_control_bar.dart';
import 'package:tab_generator/widgets/studio/formatting_section.dart';
import 'package:tab_generator/widgets/studio/note_trainer_section.dart';
import 'package:tab_generator/widgets/studio/pathways_section.dart';

void main() {
  group('StudioControlRules', () {
    test('bidirectional 7th Arpeggio <-> 3NPS exclusion, Chromatic Key guard, and Manual fretboard lock', () {
      expect(StudioControlRules.isKeyEnabled('Minor Pentatonic'), isTrue);
      expect(StudioControlRules.isKeyEnabled('Chromatic'), isFalse);

      expect(
        StudioControlRules.disabledScalesForSystem(StudioSystems.threeNps),
        ScaleCatalog.arpeggioNames,
      );
      expect(
        StudioControlRules.disabledScalesForSystem(StudioSystems.fretWindow),
        isEmpty,
      );
      expect(
        StudioControlRules.resolveScaleForSystem(
          currentScale: 'Major 7th Arpeggio',
          system: StudioSystems.threeNps,
        ),
        'Minor Pentatonic',
      );
      expect(
        StudioControlRules.disabledSystemsForScale('Dominant 7th Arpeggio'),
        {StudioSystems.threeNps},
      );
      expect(
        StudioControlRules.disabledSystemsForScale('Harmonic Minor'),
        isEmpty,
      );

      expect(StudioControlRules.isFretboardToggleEnabled(StudioSystems.manual), isFalse);
      expect(StudioControlRules.isFretboardToggleEnabled(StudioSystems.fretWindow), isTrue);
      expect(StudioControlRules.isNoteTrainerAvailable(1), isFalse);
      expect(StudioControlRules.isNoteTrainerAvailable(2), isTrue);
      expect(StudioControlRules.isGpSeekEnabled(isTrainerEnabled: true), isFalse);
      expect(StudioControlRules.canExportAllPresets(0), isFalse);
      expect(StudioControlRules.canExportAllPresets(1), isTrue);
    });

    test('disables Time Sig. Numerator on Auto, NPS Pair on non-NPS, and Auto (Lick) on Manual Entry', () {
      expect(
        StudioControlRules.disabledAccentGroupings(
          system: StudioSystems.fretWindow,
          timeSignature: 'Auto',
        ),
        {AccentGrouping.timeSigNumerator, AccentGrouping.npsPair},
      );
      expect(
        StudioControlRules.disabledAccentGroupings(
          system: StudioSystems.customNps,
          timeSignature: '7/4',
        ),
        isEmpty,
      );
      expect(
        StudioControlRules.disabledAccentGroupings(
          system: StudioSystems.manual,
          timeSignature: 'Auto',
        ),
        {
          AccentGrouping.autoLick,
          AccentGrouping.timeSigNumerator,
          AccentGrouping.npsPair,
        },
      );
      expect(
        StudioControlRules.resolveAccentGrouping(
          current: AccentGrouping.autoLick,
          system: StudioSystems.manual,
          timeSignature: 'Auto',
        ),
        AccentGrouping.custom,
      );
      expect(
        StudioControlRules.resolveAccentGrouping(
          current: AccentGrouping.autoLick,
          system: StudioSystems.manual,
          timeSignature: '7/4',
        ),
        AccentGrouping.timeSigNumerator,
      );
    });

    test('greys out step pathways and round-trip/descending directions when baseNoteCount is too small', () {
      expect(
        StudioControlRules.disabledPathways(
          system: StudioSystems.singleString,
          startString: 1,
          endString: 1,
          baseNoteCount: 3,
        ),
        {'4-Step 16th'},
      );
      expect(
        StudioControlRules.disabledPathways(
          system: StudioSystems.fretWindow,
          startString: 6,
          endString: 5,
          baseNoteCount: 2,
        ),
        {'4-Step 16th', '3-Step Triplet', 'Note Skipping'},
      );
      expect(
        StudioControlRules.disabledDirections(
          system: StudioSystems.singleString,
          startString: 1,
          endString: 1,
          baseNoteCount: 1,
        ),
        {
          DirectionRules.oneWayDescend,
          DirectionRules.ascendDescend,
          DirectionRules.descendAscend,
        },
      );
      expect(
        StudioControlRules.resolveDirection(
          current: DirectionRules.ascendDescend,
          system: StudioSystems.singleString,
          startString: 1,
          endString: 1,
          baseNoteCount: 1,
        ),
        DirectionRules.oneWayAscend,
      );
    });
  });

  group('Greyed-out widget behavior', () {
    testWidgets('FormattingSection disables Inter. Length when breakInterval is 0 and enables when > 0', (tester) async {
      final rhythmCtrl = TextEditingController(text: '16,16,8');
      final accentCtrl = TextEditingController(text: '1,0,0,0');
      addTearDown(() {
        rhythmCtrl.dispose();
        accentCtrl.dispose();
      });

      Widget buildSection(int breakInterval) => MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: FormattingSection(
                  selectedRhythmPattern: 'Straight 16ths',
                  availableRhythmPatterns: const ['Straight 16ths'],
                  selectedTimeSignature: 'Auto',
                  availableTimeSignatures: const ['Auto', '7/4'],
                  tempo: 120,
                  measuresPerLine: 1,
                  patternMultiplier: 1,
                  currentNps: '8.0',
                  customRhythmController: rhythmCtrl,
                  customAccentController: accentCtrl,
                  selectedInstrumentKey: 'Clean Electric',
                  availableInstruments: const ['Clean Electric'],
                  breakInterval: breakInterval,
                  breakLength: 4,
                  endRests: 0,
                  disabledAccentGroupings: const {
                    AccentGrouping.timeSigNumerator,
                    AccentGrouping.npsPair,
                  },
                  onAccentGroupingChanged: (_) {},
                  onRhythmChanged: (_) {},
                  onTimeSignatureChanged: (_) {},
                  onTempoChanged: (_) {},
                  onMeasuresChanged: (_) {},
                  onPatternMultiplierChanged: (_) {},
                  onCustomRhythmChanged: (_) {},
                  onCustomAccentChanged: (_) {},
                  onInstrumentChanged: (_) {},
                  onBreakIntervalChanged: (_) {},
                  onBreakLengthChanged: (_) {},
                  onEndRestsChanged: (_) {},
                ),
              ),
            ),
          );

      await tester.pumpWidget(buildSection(0));
      final TextFormField disabledField = tester.widget<TextFormField>(
        find.descendant(
          of: find.byKey(const Key('inter_length_number_field')),
          matching: find.byType(TextFormField),
        ),
      );
      expect(disabledField.enabled, isFalse);

      await tester.pumpWidget(buildSection(4));
      final TextFormField enabledField = tester.widget<TextFormField>(
        find.descendant(
          of: find.byKey(const Key('inter_length_number_field')),
          matching: find.byType(TextFormField),
        ),
      );
      expect(enabledField.enabled, isTrue);
    });

    testWidgets('PathwaysSection disables greyed-out options in dropdown and shows disabledHint', (tester) async {
      final seqCtrl = TextEditingController(text: '1,2,3,4');
      addTearDown(seqCtrl.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PathwaysSection(
                selectedPathway: 'Straight Linear',
                availablePathways: const ['Straight Linear', '4-Step 16th', 'Custom Motif Builder'],
                selectedDirection: 'One-Way (Ascend)',
                availableDirections: const ['One-Way (Ascend)', 'One-Way (Descend)'],
                selectedSystem: StudioSystems.fretWindow,
                motifTokens: const [],
                customSequenceController: seqCtrl,
                disabledPathways: const {'4-Step 16th', 'Custom Motif Builder'},
                disabledDirections: const {'One-Way (Descend)'},
                disabledHint: 'Only 3 scale notes fit in this range.',
                onPathwayChanged: (_) {},
                onDirectionChanged: (_) {},
                onMotifAdded: (_) {},
                onMotifRemoved: (_) {},
                onMotifReordered: (_, __) {},
                onClearMotifs: () {},
                onCustomSequenceChanged: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Only 3 scale notes fit in this range.'), findsOneWidget);

      final DropdownButton<String> pathwayButton = tester.widget(
        find.descendant(
          of: find.byKey(const Key('pathway_dropdown')),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      expect(pathwayButton.items!.firstWhere((i) => i.value == 'Custom Motif Builder').enabled, isFalse);
      expect(pathwayButton.items!.firstWhere((i) => i.value == '4-Step 16th').enabled, isFalse);
    });

    testWidgets('NoteTrainerSection disables switch when totalNotes < 2 and enables at >= 2', (tester) async {
      Widget buildTrainer(int total) => MaterialApp(
            home: Scaffold(
              body: NoteTrainerSection(
                isEnabled: true,
                noteCount: 1,
                totalNotes: total,
                lickLength: 4,
                onToggleEnabled: (_) {},
                onNoteCountChanged: (_) {},
              ),
            ),
          );

      await tester.pumpWidget(buildTrainer(1));
      final SwitchListTile disabledSwitch = tester.widget<SwitchListTile>(
        find.byKey(const Key('note_trainer_switch')),
      );
      expect(disabledSwitch.onChanged, isNull);
      expect(disabledSwitch.value, isFalse);
      expect(find.textContaining('need at least 2 notes'), findsOneWidget);

      await tester.pumpWidget(buildTrainer(4));
      final SwitchListTile enabledSwitch = tester.widget<SwitchListTile>(
        find.byKey(const Key('note_trainer_switch')),
      );
      expect(enabledSwitch.onChanged, isNotNull);
      expect(enabledSwitch.value, isTrue);
    });

    testWidgets('PlaybackControlBar and SavedPresetsScreen disable actions on empty state', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PlaybackControlBar(
              isPlaying: false,
              isMidiReady: true,
              isLooping: false,
              hasSequence: false,
              hasSelection: false,
              selectionStart: -1,
              selectionEnd: -1,
              endRests: ParamRanges.endRests.max,
              onEndRestsChanged: (_) {},
              onPlay: () {},
              onStop: () {},
              onToggleLoop: () {},
              onSave: () {},
              onCopy: () {},
              onClearSelection: () {},
            ),
          ),
        ),
      );
      expect(
        tester.widget<IconButton>(find.byKey(const Key('playback_save_preset_button'))).onPressed,
        isNull,
      );
      expect(
        tester.widget<IconButton>(find.byKey(const Key('playback_copy_output_button'))).onPressed,
        isNull,
      );

      Widget buildSavedScreen(List<LickPreset> presets) => MaterialApp(
            home: Scaffold(
              body: SavedPresetsScreen(
                savedPresets: presets,
                isPreviewPlaying: false,
                isPreviewLooping: false,
                onPlayPreview: (_) {},
                onStopPreview: () {},
                onTogglePreviewLoop: () {},
                onLoadPreset: (_) {},
                onDeletePresets: (_) {},
                onRenamePreset: (_, __) {},
                onExportPresets: (_) {},
                onReorderPresets: (_, __) {},
                onImport: () {},
              ),
            ),
          );

      await tester.pumpWidget(buildSavedScreen(const []));
      final Finder exportBtn = find.byKey(const Key('saved_presets_export_all_button'));
      expect(tester.widget<ButtonStyleButton>(exportBtn).onPressed, isNull);

      await tester.pumpWidget(buildSavedScreen([LickPreset.fromJson({'id': '1', 'name': 'A'})]));
      expect(tester.widget<ButtonStyleButton>(exportBtn).onPressed, isNotNull);
    });
  });
}
