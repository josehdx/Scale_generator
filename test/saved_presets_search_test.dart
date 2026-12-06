import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/screens/saved_presets_screen.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.

LickPreset createPreset({required String id, required String name, DateTime? createdAt}) {
  return LickPreset.fromJson({
    'id': id,
    'name': name,
    'createdAt': (createdAt ?? DateTime(2026, 1, 1)).toIso8601String(),
  });
}

Widget harness({
  required List<LickPreset> presets,
  Function(LickPreset)? onExportGp,
  void Function(List<String>)? onDeletePresets,
}) {
  return MaterialApp(
    home: Scaffold(
      body: SavedPresetsScreen(
        savedPresets: presets,
        isPreviewPlaying: false,
        isPreviewLooping: false,
        onPlayPreview: (_) {},
        onStopPreview: () {},
        onTogglePreviewLoop: () {},
        onLoadPreset: (_) {},
        onDeletePresets: onDeletePresets ?? (_) {},
        onRenamePreset: (_, __) {},
        onExportPresets: (_) {},
        onReorderPresets: (_, __) {},
        onImport: () {},
        onExportGp: onExportGp,
      ),
    ),
  );
}

void main() {
  group('4. Search presets by name', () {
    final presets = [
      createPreset(id: '1', name: 'E Harmonic Minor Lick bug'),
      createPreset(id: '2', name: 'horizontal bug'),
      createPreset(id: '3', name: 'A Minor Pentatonic Run'),
    ];

    testWidgets('search field is present and finds a preset by partial, case-insensitive name', (tester) async {
      await tester.pumpWidget(harness(presets: presets));
      expect(find.byKey(const Key('saved_presets_search_field')), findsOneWidget);
      expect(find.text('E Harmonic Minor Lick bug'), findsOneWidget);
      expect(find.text('horizontal bug'), findsOneWidget);
      expect(find.text('A Minor Pentatonic Run'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('saved_presets_search_field')), 'minor');
      await tester.pump();

      expect(find.text('E Harmonic Minor Lick bug'), findsOneWidget);
      expect(find.text('A Minor Pentatonic Run'), findsOneWidget);
      expect(find.text('horizontal bug'), findsNothing);
    });

    testWidgets('a query matching nothing shows a clear message, not an empty screen', (tester) async {
      await tester.pumpWidget(harness(presets: presets));
      await tester.enterText(find.byKey(const Key('saved_presets_search_field')), 'zzz_no_match');
      await tester.pump();
      expect(find.textContaining('No presets match'), findsOneWidget);
      for (final p in presets) {
        expect(find.text(p.name), findsNothing);
      }
    });

    testWidgets('clearing the search restores the full list', (tester) async {
      await tester.pumpWidget(harness(presets: presets));
      await tester.enterText(find.byKey(const Key('saved_presets_search_field')), 'horizontal');
      await tester.pump();
      expect(find.text('E Harmonic Minor Lick bug'), findsNothing);

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump();
      expect(find.text('E Harmonic Minor Lick bug'), findsOneWidget);
      expect(find.text('horizontal bug'), findsOneWidget);
      expect(find.text('A Minor Pentatonic Run'), findsOneWidget);
    });

    testWidgets('an empty library still shows its own message, not the search bar', (tester) async {
      await tester.pumpWidget(harness(presets: const []));
      expect(find.byKey(const Key('saved_presets_search_field')), findsNothing);
      expect(find.textContaining('No presets saved yet'), findsOneWidget);
    });
  });

  group('2. "Save as .gp" per preset', () {
    final presets = [createPreset(id: '1', name: 'Zebra Lick')];

    testWidgets('menu offers "Save as .gp" and calls onExportGp with the right preset', (tester) async {
      LickPreset? exported;
      await tester.pumpWidget(harness(presets: presets, onExportGp: (p) => exported = p));

      // Not find.byIcon(Icons.more_vert): PopupMenuButton's default icon is
      // Icons.adaptive.more, which renders as more_horiz on macOS/iOS test
      // runs and more_vert elsewhere - targeting the widget type is robust
      // to whichever host OS runs `flutter test`.
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      expect(find.text('Save as .gp'), findsOneWidget);

      await tester.tap(find.text('Save as .gp'));
      await tester.pumpAndSettle();
      expect(exported?.id, '1');
    });

    testWidgets('the menu item is absent when onExportGp is not provided', (tester) async {
      await tester.pumpWidget(harness(presets: presets)); // onExportGp defaults to null
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      expect(find.text('Save as .gp'), findsNothing);
    });
  });
}
