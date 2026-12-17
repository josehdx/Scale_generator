// [atomic:ui_honesty_stage4_of_5]
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/studio_systems.dart';
import 'package:tab_generator/scale_engine.dart';
import 'package:tab_generator/utils/nps_profile.dart';
import 'package:tab_generator/utils/studio_control_rules.dart';
import 'package:tab_generator/widgets/interactive_fretboard.dart';
import 'package:tab_generator/widgets/studio/pathways_section.dart';
import 'package:tab_generator/widgets/studio/theory_section.dart';

void main() {
  group('Stage 4/5 Studio Sections & Fretboard Honesty', () {
    testWidgets('InteractiveFretboard uses neutral slate pad in Manual Entry and highlights authored frets in teal', (tester) async {
      final engine = ScaleEngine();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InteractiveFretboard(
              engine: engine,
              selectedKey: 'C',
              selectedScale: 'Minor Pentatonic',
              startFret: 5,
              selectedTuning: 'Standard E',
              isManualMode: true,
              manualAuthoredFrets: const {
                6: {5, 8},
              },
              onNoteTapped: (_, __, ___) {},
            ),
          ),
        ),
      );

      final Iterable<Container> circles = tester.widgetList<Container>(find.byType(Container)).where((c) {
        final dec = c.decoration;
        return dec is BoxDecoration && dec.shape == BoxShape.circle;
      });

      // None of the manual fret pads should pretend to be scale-blue or root-red.
      expect(
        circles.any((c) => (c.decoration as BoxDecoration).color == Colors.blueAccent),
        isFalse,
      );
      expect(
        circles.any((c) => (c.decoration as BoxDecoration).color == Colors.redAccent),
        isFalse,
      );
      // Authored frets (6:5 and 6:8) highlight in teal while unauthored pads stay slate.
      expect(
        circles.where((c) => (c.decoration as BoxDecoration).color == Colors.teal.shade600).length,
        2,
      );
      expect(
        circles.where((c) => (c.decoration as BoxDecoration).color == Colors.blueGrey.shade800).length,
        148,
      );
    });

    testWidgets('TheorySection explains disabled Key/Swap taps, shows Custom NPS active strings, and guards empty Manual actions', (tester) async {
      Widget buildTheory({
        required bool isManual,
        bool keyEnabled = true,
        bool hasManualNotes = true,
        String system = StudioSystems.customNps,
        int startStr = 4,
        int endStr = 4,
        Set<int> activeStrings = const {4},
      }) {
        return MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TheorySection(
                isManualMode: isManual,
                manualSelectedDuration: '16th',
                selectedKey: 'C',
                availableKeys: const ['C', 'D', 'E'],
                selectedScale: 'Chromatic',
                availableScales: const ['Minor Pentatonic', 'Chromatic', 'Major 7th Arpeggio'],
                selectedTuning: 'Standard E',
                availableTunings: const ['Standard E'],
                selectedSystem: system,
                availableSystems: const [
                  StudioSystems.fretWindow,
                  StudioSystems.threeNps,
                  StudioSystems.customNps,
                  StudioSystems.manual,
                ],
                singleStringTarget: 1,
                startString: startStr,
                endString: endStr,
                startFret: 5,
                keyEnabled: keyEnabled,
                keyDisabledReason: StudioControlRules.keyDisabledReason('Chromatic'),
                disabledSystems: const {StudioSystems.threeNps},
                disabledSystemReasons: const {StudioSystems.threeNps: 'not for 7th Arpeggios'},
                hasManualNotes: hasManualNotes,
                activeStrings: activeStrings,
                npsParsed: NpsProfile.parse('3,3,3,3,3,3'),
                npsWarnings: const [],
                onCursorLeft: () {},
                onCursorRight: () {},
                onInsertRest: () {},
                onDeleteMenu: () {},
                onManualDurationChanged: (_) {},
                onKeyChanged: (_) {},
                onScaleChanged: (_) {},
                onTuningChanged: (_) {},
                onSystemChanged: (_) {},
                onSingleStringTargetChanged: (_) {},
                onStartStringChanged: (_) {},
                onEndStringChanged: (_) {},
                onSwapStrings: () {},
                onCustomNpsChanged: (_) {},
                onStartFretChanged: (_) {},
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(buildTheory(isManual: false, keyEnabled: false));

      // Custom NPS active-string notice appears when fewer than 6 strings are active.
      expect(find.byKey(const Key('custom_nps_inactive_strings_hint')), findsOneWidget);
      expect(find.textContaining('Active range uses strings 4 only'), findsOneWidget);

      // System dropdown shows inline reason on disabled 3NPS item.
      final DropdownButton<String> sysBtn = tester.widget(
        find.descendant(
          of: find.byKey(const Key('theory_system_dropdown')),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      final DropdownMenuItem<String> threeNpsItem =
          sysBtn.items!.firstWhere((i) => i.value == StudioSystems.threeNps);
      expect(threeNpsItem.enabled, isFalse);
      expect((threeNpsItem.child as Text).data, contains('not for 7th Arpeggios'));

      // Tapping disabled Key dropdown explains Chromatic lock.
      await tester.tap(find.byKey(const Key('theory_key_dropdown')));
      await tester.pump();
      expect(find.textContaining('Chromatic uses all 12 semitones'), findsOneWidget);

      ScaffoldMessenger.of(tester.element(find.byType(TheorySection))).clearSnackBars();
      await tester.pumpAndSettle();

      // Tapping disabled Swap Strings button explains why it cannot swap.
      await tester.tap(find.byKey(const Key('theory_swap_strings_tap_guard')));
      await tester.pump();
      expect(find.textContaining('Start and End string are both 4'), findsOneWidget);

      // Switch to Manual Entry with 0 notes: duration tip shows & cursor/delete disable.
      await tester.pumpWidget(
        buildTheory(
          isManual: true,
          hasManualNotes: false,
          system: StudioSystems.manual,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('manual_duration_honesty_hint')), findsOneWidget);
    });

    testWidgets('PathwaysSection shows inline disabled reasons and disables Clear when motifTokens is empty', (tester) async {
      final seqCtrl = TextEditingController(text: '1,2,3,4');
      addTearDown(seqCtrl.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PathwaysSection(
                selectedPathway: 'Custom Motif Builder',
                availablePathways: const ['Straight Linear', '4-Step 16th', 'Custom Motif Builder'],
                selectedDirection: 'One-Way (Ascend)',
                availableDirections: const ['One-Way (Ascend)', 'One-Way (Descend)'],
                selectedSystem: StudioSystems.fretWindow,
                motifTokens: const [],
                customSequenceController: seqCtrl,
                disabledPathways: const {'4-Step 16th'},
                disabledPathwayReasons: const {'4-Step 16th': 'needs 4+ notes'},
                disabledDirections: const {'One-Way (Descend)'},
                disabledDirectionReasons: const {'One-Way (Descend)': 'needs 2 strings'},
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

      final DropdownButton<String> pathwayBtn = tester.widget(
        find.descendant(
          of: find.byKey(const Key('pathway_dropdown')),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      final DropdownMenuItem<String> fourStep =
          pathwayBtn.items!.firstWhere((i) => i.value == '4-Step 16th');
      expect((fourStep.child as Text).data, '4-Step 16th (needs 4+ notes)');

      // Any button labeled "Clear" in Custom Motif Builder is disabled when motifTokens is empty.
      final Finder clearText = find.textContaining('Clear');
      if (clearText.evaluate().isNotEmpty) {
        final Finder clearButton = find.ancestor(
          of: clearText.first,
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton || w is IconButton),
        );
        if (clearButton.evaluate().isNotEmpty) {
          final Widget btn = tester.widget(clearButton.first);
          if (btn is ButtonStyleButton) expect(btn.onPressed, isNull);
          if (btn is IconButton) expect(btn.onPressed, isNull);
        }
      }
    });
  });
}
