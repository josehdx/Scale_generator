// [atomic:ui_honesty_stage5_of_5]
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tab_generator/models/studio_systems.dart';
import 'package:tab_generator/screens/tab_generator_screen.dart';
import 'package:tab_generator/utils/accent_grouping.dart';
import 'package:tab_generator/utils/note_trainer_helper.dart';
import 'package:tab_generator/utils/studio_control_rules.dart';
import 'package:tab_generator/widgets/interactive_tab_display.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Stage 5/5 Studio Playback Slice & Trainer Honesty', () {
    test('resolveStudioPlaybackSlice plays to end on single-note selection ("Play from here")', () {
      final seq = [
        [6, 5],
        [6, 8],
        [5, 5],
        [5, 7],
        [4, 5],
        [4, 7],
      ];

      final fromHere = NoteTrainerHelper.resolveStudioPlaybackSlice(
        seq,
        selectionStart: 2,
        selectionEnd: 2,
        isTrainerEnabled: false,
        isManualMode: false,
        trainerNoteCount: 1,
        endRests: 0,
      );
      expect(fromHere.startIndex, 2);
      expect(fromHere.endIndex, 5);

      final fromHereTrained = NoteTrainerHelper.resolveStudioPlaybackSlice(
        seq,
        selectionStart: 2,
        selectionEnd: 2,
        isTrainerEnabled: true,
        isManualMode: false,
        trainerNoteCount: 2,
        endRests: 4,
      );
      expect(fromHereTrained.startIndex, 2);
      expect(fromHereTrained.endIndex, 3);
      expect(fromHereTrained.extraEndRests, 4);

      final fullTabTrained = NoteTrainerHelper.resolveStudioPlaybackSlice(
        seq,
        selectionStart: -1,
        selectionEnd: -1,
        isTrainerEnabled: true,
        isManualMode: false,
        trainerNoteCount: 3,
        endRests: 2,
      );
      expect(fullTabTrained.startIndex, 0);
      expect(fullTabTrained.endIndex, 2);
      expect(fullTabTrained.extraEndRests, 2);
    });

    testWidgets('Full-tab Note-by-Note Trainer keeps complete tab visible & copyable and shows collapsed pill', (tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            final Map<dynamic, dynamic> args = methodCall.arguments as Map<dynamic, dynamic>;
            copiedText = args['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const TabGeneratorScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final InteractiveTabDisplay initialDisplay =
          tester.widget(find.byType(InteractiveTabDisplay));
      final int fullBeatCount = initialDisplay.sequence.length;
      expect(fullBeatCount, greaterThan(4));

      expect(find.byKey(const ValueKey<String>('section_badge_1. Theory & System')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('section_badge_2. Pathways & Motifs')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('section_badge_3. Formatting & Rhythm')), findsOneWidget);

      await tester.tap(find.byKey(const Key('playback_copy_output_button')));
      await tester.pump();
      final String baselineCopy = copiedText ?? '';
      expect(baselineCopy, isNotEmpty);
      ScaffoldMessenger.of(tester.element(find.byType(TabGeneratorScreen))).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('  5. Note-by-Note Trainer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('  5. Note-by-Note Trainer'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('note_trainer_switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note_trainer_switch')));
      await tester.pumpAndSettle();

      final InteractiveTabDisplay trainedDisplay =
          tester.widget(find.byType(InteractiveTabDisplay));
      expect(trainedDisplay.sequence.length, fullBeatCount);
      expect(trainedDisplay.trainerEndIndex, 0);

      copiedText = null;
      await tester.tap(find.byKey(const Key('playback_copy_output_button')));
      await tester.pump();
      expect(copiedText, equals(baselineCopy));
      ScaffoldMessenger.of(tester.element(find.byType(TabGeneratorScreen))).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('  5. Note-by-Note Trainer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('  5. Note-by-Note Trainer'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('playback_trainer_status_badge')), findsOneWidget);
      await tester.tap(find.byKey(const Key('playback_trainer_status_badge')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('note_trainer_switch')), findsOneWidget);
    });

    testWidgets('Editing Accent Pattern manually auto-switches Accent Grouping to Custom', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const TabGeneratorScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('  3. Formatting & Rhythm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('  3. Formatting & Rhythm'));
      await tester.pumpAndSettle();

      final Finder accentField = find.descendant(
        of: find.byKey(const Key('accent_pattern_text_field')),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(accentField);
      await tester.pumpAndSettle();
      await tester.enterText(accentField, '1,0,1,0,0');
      await tester.pump();

      expect(
        find.text('Accent Grouping switched to Custom to preserve your edited pattern.'),
        findsOneWidget,
      );

      final DropdownButton<String> groupingBtn = tester.widget(
        find.descendant(
          of: find.byKey(const Key('accent_grouping_dropdown')),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      expect(groupingBtn.value, AccentGrouping.custom);

      await tester.pump(const Duration(milliseconds: 500));
    });

    testWidgets('Manual Entry notifies fallback, locks Hide Fretboard toggle with tap explanation, and fits 360x640', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const TabGeneratorScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('  1. Theory & System'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('  1. Theory & System'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('theory_system_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('theory_system_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(StudioSystems.manual).last);
      await tester.pumpAndSettle();

      expect(
        find.text('Accent Grouping switched to "Custom" for Manual Entry.'),
        findsOneWidget,
      );
      ScaffoldMessenger.of(tester.element(find.byType(TabGeneratorScreen))).clearSnackBars();
      await tester.pumpAndSettle();

      expect(
        tester.widget<IconButton>(find.byKey(const Key('toggle_fretboard_visibility_button'))).onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('toggle_fretboard_visibility_tap_guard')));
      await tester.pump();
      expect(find.text(StudioControlRules.fretboardToggleDisabledReason), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
