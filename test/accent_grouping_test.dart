// [atomic:option4_stage2_accent_grouping_ui]
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/models/preset_sanitizer.dart';
import 'package:tab_generator/models/studio_systems.dart';
import 'package:tab_generator/utils/accent_grouping.dart';
import 'package:tab_generator/widgets/studio/formatting_section.dart';

void main() {
  group('AccentGrouping targetLength', () {
    test('Auto (Lick) matches LickLength defaults', () {
      expect(
        AccentGrouping.targetLength(
          mode: AccentGrouping.autoLick,
          system: StudioSystems.customNps,
          pathway: 'Straight Linear',
          motifTokens: 4,
          indexCount: 4,
          timeSignature: '7/4',
          customNps: '3,4,3,4,3,4',
          startString: 1,
          endString: 6,
        ),
        4,
      );
      expect(
        AccentGrouping.targetLength(
          mode: AccentGrouping.autoLick,
          system: StudioSystems.fretWindow,
          pathway: 'Custom Motif Builder',
          motifTokens: 10,
          indexCount: 0,
          timeSignature: '4/4',
          customNps: '3,3,3,3,3,3',
          startString: 6,
          endString: 1,
        ),
        10,
      );
    });

    test('Time Sig. Numerator inherits 7 from 7/4 and 7/8 and falls back on Auto', () {
      expect(
        AccentGrouping.targetLength(
          mode: AccentGrouping.timeSigNumerator,
          system: StudioSystems.customNps,
          pathway: 'Straight Linear',
          motifTokens: 0,
          indexCount: 0,
          timeSignature: '7/4',
          customNps: '3,4,3,4,3,4',
          startString: 1,
          endString: 6,
        ),
        7,
      );
      expect(
        AccentGrouping.targetLength(
          mode: AccentGrouping.timeSigNumerator,
          system: StudioSystems.customNps,
          pathway: 'Straight Linear',
          motifTokens: 0,
          indexCount: 0,
          timeSignature: '7/8',
          customNps: '3,4,3,4,3,4',
          startString: 1,
          endString: 6,
        ),
        7,
      );
      expect(
        AccentGrouping.targetLength(
          mode: AccentGrouping.timeSigNumerator,
          system: StudioSystems.customNps,
          pathway: 'Straight Linear',
          motifTokens: 0,
          indexCount: 0,
          timeSignature: 'Auto',
          customNps: '3,4,3,4,3,4',
          startString: 1,
          endString: 6,
        ),
        4,
      );
    });

    test('NPS Pair sums the first two strings in sweep direction (3,4,3,4,3,4 -> 7)', () {
      expect(
        AccentGrouping.targetLength(
          mode: AccentGrouping.npsPair,
          system: StudioSystems.customNps,
          pathway: 'Straight Linear',
          motifTokens: 0,
          indexCount: 0,
          timeSignature: 'Auto',
          customNps: '3,4,3,4,3,4',
          startString: 1,
          endString: 6,
        ),
        7,
      );
      expect(
        AccentGrouping.targetLength(
          mode: AccentGrouping.npsPair,
          system: StudioSystems.threeNps,
          pathway: 'Straight Linear',
          motifTokens: 0,
          indexCount: 0,
          timeSignature: 'Auto',
          customNps: '3,3,3,3,3,3',
          startString: 6,
          endString: 1,
        ),
        6,
      );
      expect(
        AccentGrouping.targetLength(
          mode: AccentGrouping.npsPair,
          system: StudioSystems.fretWindow,
          pathway: 'Straight Linear',
          motifTokens: 0,
          indexCount: 0,
          timeSignature: 'Auto',
          customNps: '3,4,3,4,3,4',
          startString: 6,
          endString: 1,
        ),
        4,
      );
    });

    test('Custom mode returns null so user pattern length is never overridden', () {
      expect(
        AccentGrouping.targetLength(
          mode: AccentGrouping.custom,
          system: StudioSystems.customNps,
          pathway: 'Straight Linear',
          motifTokens: 0,
          indexCount: 0,
          timeSignature: '7/4',
          customNps: '3,4,3,4,3,4',
          startString: 1,
          endString: 6,
        ),
        isNull,
      );
    });
  });

  group('LickPreset and PresetSanitizer AccentGrouping integration', () {
    test('legacy JSON without accentGrouping defaults to Auto (Lick) and round-trips new modes', () {
      final legacy = LickPreset.fromJson({'name': 'Legacy'});
      expect(legacy.accentGrouping, AccentGrouping.autoLick);

      final custom = legacy.copyWith(accentGrouping: AccentGrouping.npsPair);
      final roundTrip = LickPreset.fromJson(custom.toJson());
      expect(roundTrip.accentGrouping, AccentGrouping.npsPair);
    });

    test('sanitizer auto-fills 7 steps for Time Sig. Numerator and NPS Pair, and preserves Custom', () {
      final byTimeSig = LickPreset.fromJson({
        'system': StudioSystems.customNps,
        'fragment': '1-6',
        'customNps': '3,4,3,4,3,4',
        'pathway': 'Straight Linear',
        'timeSignature': '7/4',
        'accentGrouping': AccentGrouping.timeSigNumerator,
        'customAccentString': '1,0,0,0',
      });
      final (healedTimeSig, timeSigIssues) = PresetSanitizer.validateAndSanitize(byTimeSig);
      expect(healedTimeSig.customAccentString, '1,0,0,0,0,0,0');
      expect(timeSigIssues, isEmpty);

      final byNps = byTimeSig.copyWith(
        timeSignature: 'Auto',
        accentGrouping: AccentGrouping.npsPair,
      );
      final (healedNps, npsIssues) = PresetSanitizer.validateAndSanitize(byNps);
      expect(healedNps.customAccentString, '1,0,0,0,0,0,0');
      expect(npsIssues, isEmpty);

      final custom = byTimeSig.copyWith(
        timeSignature: 'Auto',
        accentGrouping: AccentGrouping.custom,
        customAccentString: '1,0,0,1,0,0,0',
      );
      final (healedCustom, customIssues) = PresetSanitizer.validateAndSanitize(custom);
      expect(healedCustom.customAccentString, '1,0,0,1,0,0,0');
      expect(customIssues, isEmpty);
    });
  });

  testWidgets('FormattingSection renders Accent Grouping dropdown and notifies changes', (tester) async {
    String selected = AccentGrouping.autoLick;
    final rhythmCtrl = TextEditingController(text: '16,16,8');
    final accentCtrl = TextEditingController(text: '1,0,0,0');
    addTearDown(() {
      rhythmCtrl.dispose();
      accentCtrl.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, setState) {
                return FormattingSection(
                  selectedRhythmPattern: 'Straight 16ths',
                  availableRhythmPatterns: const ['Straight 16ths'],
                  selectedTimeSignature: '7/4',
                  availableTimeSignatures: const ['Auto', '7/4'],
                  tempo: 120,
                  measuresPerLine: 1,
                  patternMultiplier: 1,
                  currentNps: '8.0',
                  customRhythmController: rhythmCtrl,
                  customAccentController: accentCtrl,
                  selectedInstrumentKey: 'Clean Electric',
                  availableInstruments: const ['Clean Electric'],
                  breakInterval: 0,
                  breakLength: 0,
                  endRests: 0,
                  selectedAccentGrouping: selected,
                  availableAccentGroupings: AccentGrouping.all,
                  accentGroupingCaption: AccentGrouping.describe(
                    mode: selected,
                    length: selected == AccentGrouping.timeSigNumerator ? 7 : 4,
                    timeSignature: '7/4',
                    system: StudioSystems.customNps,
                  ),
                  onAccentGroupingChanged: (v) {
                    if (v != null) setState(() => selected = v);
                  },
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
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('accent_grouping_dropdown')), findsOneWidget);
    expect(find.textContaining('active lick length'), findsOneWidget);

    await tester.tap(find.byKey(const Key('accent_grouping_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AccentGrouping.timeSigNumerator).last);
    await tester.pumpAndSettle();

    expect(selected, AccentGrouping.timeSigNumerator);
    expect(find.textContaining('Auto-filling 7 steps from Time Sig. 7/4'), findsOneWidget);
  });
}
