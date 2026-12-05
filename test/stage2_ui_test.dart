import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/main.dart';
import 'package:tab_generator/utils/nps_profile.dart';
import 'package:tab_generator/widgets/interactive_fretboard.dart';
import 'package:tab_generator/widgets/playback_control_bar.dart';
import 'package:tab_generator/widgets/studio/nps_editor.dart';
import 'package:tab_generator/widgets/studio/studio_components.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.

void main() {
  group('2.2 CommaListFormatter (rhythm, accent and index fields)', () {
    test('space, dot and semicolon become one comma; letters are dropped', () {
      expect(CommaListFormatter.clean('16 16 8'), '16,16,8');
      expect(CommaListFormatter.clean('1..2;;3'), '1,2,3');
      expect(CommaListFormatter.clean('1a,b2'), '1,2');
      expect(CommaListFormatter.clean(',,5'), '5');
      expect(CommaListFormatter.clean(''), '');
    });

    test('a trailing comma is kept while typing', () {
      expect(CommaListFormatter.clean('16,16,8,'), '16,16,8,');
    });

    test('the cursor follows the cleaned text', () {
      const CommaListFormatter f = CommaListFormatter();
      final TextEditingValue spaced = f.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '16 16', selection: TextSelection.collapsed(offset: 5)),
      );
      expect(spaced.text, '16,16');
      expect(spaced.selection.baseOffset, 5);

      // A letter typed in the middle is dropped and the cursor stays where it was.
      final TextEditingValue letter = f.formatEditUpdate(
        const TextEditingValue(text: '1,2'),
        const TextEditingValue(text: '1x,2', selection: TextSelection.collapsed(offset: 2)),
      );
      expect(letter.text, '1,2');
      expect(letter.selection.baseOffset, 1);
    });
  });

  group('2.2 NpsEditor (no keyboard needed)', () {
    Future<List<String>> pumpEditor(WidgetTester tester, String text) async {
      final List<String> changes = [];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: NpsEditor(profile: NpsProfile.parse(text), onChanged: changes.add),
          ),
        ),
      ));
      return changes;
    }

    testWidgets('plus and minus change one string and report the new text', (tester) async {
      final changes = await pumpEditor(tester, '3,3,4,3,4,3');
      await tester.tap(find.byTooltip('More notes on string 2 (B)'));
      expect(changes.last, '3,4,4,3,4,3');
      await tester.tap(find.byTooltip('Fewer notes on string 3 (G)'));
      expect(changes.last, '3,3,3,3,4,3');
      expect(changes.length, 2);
    });

    testWidgets('shows the strings in label order 1 e ... 6 E', (tester) async {
      await pumpEditor(tester, '3,3,4,3,4,3');
      expect(find.text('e'), findsOneWidget);
      expect(find.text('E'), findsOneWidget);
      expect(find.text('20 notes, played from the 6th string up'), findsOneWidget);
    });

    testWidgets('limits: 8 notes per string, 0 minimum, never an empty profile', (tester) async {
      final changes = await pumpEditor(tester, '0,0,0,0,0,8');
      await tester.tap(find.byTooltip('More notes on string 6 (E)')); // already 8
      await tester.tap(find.byTooltip('Fewer notes on string 1 (e)')); // already 0
      expect(changes, isEmpty);
    });

    testWidgets('the last remaining note cannot be removed', (tester) async {
      final changes = await pumpEditor(tester, '0,0,0,0,0,1');
      await tester.tap(find.byTooltip('Fewer notes on string 6 (E)'));
      expect(changes, isEmpty);
    });
  });

  group('2.1 keyboard and layout (360 x 640 dp phone)', () {
    testWidgets('with the keyboard open the form keeps a usable scroll area', (tester) async {
      tester.view.devicePixelRatio = 3.0;
      tester.view.physicalSize = const Size(1080, 1920); // 360 x 640 dp
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const TabGeneratorApp());
      await tester.pump(const Duration(milliseconds: 100));

      // The form is the only vertical scroll view that dismisses the keyboard on drag.
      final Finder body = find.byWidgetPredicate((w) =>
          w is SingleChildScrollView && w.keyboardDismissBehavior == ScrollViewKeyboardDismissBehavior.onDrag);
      expect(body, findsOneWidget);

      // Keyboard closed: transport bar pinned, fretboard scrolls with the form.
      expect(find.byType(PlaybackControlBar), findsOneWidget);
      expect(find.descendant(of: body, matching: find.byType(InteractiveFretboard)), findsOneWidget);

      // Open a 300 dp keyboard.
      tester.view.viewInsets = const FakeViewPadding(bottom: 900); // 300 dp * 3
      await tester.pump();

      expect(find.byType(PlaybackControlBar), findsNothing);
      final double visibleHeight = tester.getSize(body).height;
      // 640 - app bar (56) - page chips (48) - keyboard (300) = 236 dp available.
      // The old layout (pinned 225 dp fretboard + transport bar) left less than zero.
      expect(visibleHeight, greaterThanOrEqualTo(200));

      // Keyboard closed again: transport bar is back.
      tester.view.resetViewInsets();
      await tester.pump();
      expect(find.byType(PlaybackControlBar), findsOneWidget);
    });
  });
}
