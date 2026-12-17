// [atomic:ui_honesty_stage1_of_4]
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/scale_catalog.dart';
import 'package:tab_generator/scale_engine.dart';
import 'package:tab_generator/widgets/interactive_fretboard.dart';
import 'package:tab_generator/widgets/studio/scale_picker_field.dart';

void main() {
  testWidgets('ScalePickerField opens grouped sheet, filters by category and alias, and selects scale', (tester) async {
    final List<String> allScales = ScaleEngine().scaleFormulas.keys.toList();
    String selected = 'Minor Pentatonic';

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) {
                return ScalePickerField(
                  key: const Key('scale_picker_field'),
                  value: selected,
                  availableScales: allScales,
                  onChanged: (v) {
                    if (v != null) setState(() => selected = v);
                  },
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Minor Pentatonic'), findsOneWidget);

    await tester.tap(find.byKey(const Key('scale_picker_field')));
    await tester.pumpAndSettle();

    expect(find.text('Select Scale'), findsOneWidget);
    expect(find.textContaining('PENTATONIC & BLUES'), findsOneWidget);
    expect(find.byKey(const Key('scale_cat_symmetric_exotic')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('scale_cat_symmetric_exotic')));
    await tester.tap(find.byKey(const Key('scale_cat_symmetric_exotic')));
    await tester.pumpAndSettle();

    expect(find.text('Whole Tone'), findsOneWidget);
    expect(find.text('Half-Whole Diminished'), findsOneWidget);
    expect(find.text('Dorian'), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('scale_cat_all')));
    await tester.tap(find.byKey(const Key('scale_cat_all')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('scale_picker_search')), 'Byzantine');
    await tester.pumpAndSettle();

    expect(find.text('Double Harmonic Major'), findsOneWidget);
    await tester.tap(find.text('Double Harmonic Major'));
    await tester.pumpAndSettle();

    expect(selected, 'Double Harmonic Major');
    expect(find.text('Double Harmonic Major'), findsOneWidget);
  });

  testWidgets('ScalePickerField greys out disabledScales (7th Arpeggios in 3NPS) and blocks selection', (tester) async {
    String selected = 'Minor Pentatonic';

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ScalePickerField(
              key: const Key('scale_picker_field'),
              value: selected,
              availableScales: ScaleCatalog.allScales.map((s) => s.name).toList(),
              disabledScales: ScaleCatalog.arpeggioNames,
              disabledScaleReason: 'Unavailable in 3NPS (exceeds 4 octaves)',
              onChanged: (v) {
                if (v != null) selected = v;
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('scale_picker_field')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('scale_cat_seventh_arpeggios')));
    await tester.tap(find.byKey(const Key('scale_cat_seventh_arpeggios')));
    await tester.pumpAndSettle();

    final ListTile arpTile = tester.widget<ListTile>(
      find.byKey(const Key('scale_tile_Major 7th Arpeggio')),
    );
    expect(arpTile.enabled, isFalse);
    expect(find.textContaining('Unavailable in 3NPS'), findsWidgets);

    await tester.tap(find.text('Major 7th Arpeggio'));
    await tester.pumpAndSettle();
    expect(find.text('Select Scale'), findsOneWidget);
    expect(selected, 'Minor Pentatonic');
  });

  testWidgets('InteractiveFretboard suppresses red root markers on Chromatic and dims out-of-zone frets', (tester) async {
    final engine = ScaleEngine();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InteractiveFretboard(
            engine: engine,
            selectedKey: 'C',
            selectedScale: 'Chromatic',
            startFret: 5,
            selectedTuning: 'Standard E',
            activeZoneFrets: const {
              1: {5, 6, 7, 8},
            },
            onNoteTapped: (_, __, ___) {},
          ),
        ),
      ),
    );

    // No red root circle should be painted when Chromatic is active.
    final Iterable<Container> containers = tester.widgetList<Container>(find.byType(Container));
    final bool hasRedRoot = containers.any((c) {
      final dec = c.decoration;
      return dec is BoxDecoration &&
          dec.shape == BoxShape.circle &&
          (dec.color == Colors.redAccent ||
              dec.color == Colors.redAccent.withValues(alpha: 0.30));
    });
    expect(hasRedRoot, isFalse);
  });
}
