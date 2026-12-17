// [atomic:ui_honesty_stage2_of_4]
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/gp_track.dart';
import 'package:tab_generator/utils/accent_grouping.dart';
import 'package:tab_generator/utils/studio_control_rules.dart';
import 'package:tab_generator/widgets/playback_control_bar.dart';
import 'package:tab_generator/widgets/studio/formatting_section.dart';
import 'package:tab_generator/widgets/studio/note_trainer_section.dart';
import 'package:tab_generator/widgets/studio/studio_components.dart';

void main() {
  group('Stage 2/4 UI Honesty Widgets & Rules', () {
    test('StudioControlRules.lowVelocityAccentNotice warns only on 2..19 tokens', () {
      expect(StudioControlRules.lowVelocityAccentNotice('1,0,0,0'), isNull);
      expect(StudioControlRules.lowVelocityAccentNotice('1, 0, 80, 127'), isNull);
      expect(
        StudioControlRules.lowVelocityAccentNotice('1, 2, 0, 15'),
        contains('Values 2, 15 are raw MIDI velocities'),
      );
    });

    testWidgets('StudioDropdown shows inline disabled item reasons and tap-to-explain SnackBar when disabled', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StudioDropdown(
                  key: const Key('test_enabled_dropdown'),
                  label: 'Pathway',
                  value: 'Straight Linear',
                  items: const ['Straight Linear', '4-Step 16th'],
                  disabledItems: const {'4-Step 16th'},
                  disabledItemReasons: const {'4-Step 16th': 'needs 4+ notes'},
                  onChanged: (_) {},
                ),
                StudioDropdown(
                  key: const Key('test_disabled_key_dropdown'),
                  label: 'Key',
                  value: 'C',
                  items: const ['C', 'D'],
                  enabled: false,
                  disabledReason: StudioControlRules.keyDisabledReason('Chromatic'),
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        ),
      );

      final DropdownButton<String> btn = tester.widget(
        find.descendant(
          of: find.byKey(const Key('test_enabled_dropdown')),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      final DropdownMenuItem<String> disabledItem =
          btn.items!.firstWhere((i) => i.value == '4-Step 16th');
      expect(disabledItem.enabled, isFalse);
      expect((disabledItem.child as Text).data, '4-Step 16th (needs 4+ notes)');

      // Tapping the disabled Key dropdown explains why it is locked.
      await tester.tap(find.byKey(const Key('test_disabled_key_dropdown')));
      await tester.pump();
      expect(find.textContaining('Chromatic uses all 12 semitones'), findsOneWidget);
    });

    testWidgets('FormattingSection shows 0 in disabled Inter. Length, explains on tap, and warns on velocity 2..19', (tester) async {
      final rhythmCtrl = TextEditingController(text: '16,16,8');
      final accentCtrl = TextEditingController(text: '1,2,0,0');
      addTearDown(() {
        rhythmCtrl.dispose();
        accentCtrl.dispose();
      });

      Widget buildFormatting({required int breakInterval, int multiplier = 1}) => MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: FormattingSection(
                  selectedRhythmPattern: 'Straight 16ths',
                  availableRhythmPatterns: const ['Straight 16ths'],
                  selectedTimeSignature: 'Auto',
                  availableTimeSignatures: const ['Auto', '7/4'],
                  tempo: 120,
                  measuresPerLine: 1,
                  patternMultiplier: multiplier,
                  lickLengthForMultiplier: 6,
                  currentNps: '8.0',
                  customRhythmController: rhythmCtrl,
                  customAccentController: accentCtrl,
                  selectedInstrumentKey: 'Clean Electric',
                  availableInstruments: const ['Clean Electric'],
                  breakInterval: breakInterval,
                  breakLength: 4,
                  endRests: 0,
                  disabledAccentGroupings: const {AccentGrouping.timeSigNumerator},
                  disabledAccentGroupingReasons: const {
                    AccentGrouping.timeSigNumerator: 'pick a Time Sig.',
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

      await tester.pumpWidget(buildFormatting(breakInterval: 0, multiplier: 2));

      // Disabled Inter. Length displays 0 (not stale 4) when Inter. Break is 0.
      final TextFormField disabledInterLen = tester.widget(
        find.descendant(
          of: find.byKey(const Key('inter_length_number_field')),
          matching: find.byType(TextFormField),
        ),
      );
      expect(disabledInterLen.enabled, isFalse);
      expect(disabledInterLen.controller!.text, '0');

      // Low raw velocity 2 warning & X Pattern caption appear honestly.
      expect(find.textContaining('raw MIDI velocities (very quiet)'), findsOneWidget);
      expect(find.textContaining('repeats each 6-note group 2x'), findsOneWidget);

      // Tapping disabled Inter. Length shows the unlock SnackBar.
      await tester.tap(find.byKey(const Key('inter_length_number_field')));
      await tester.pump();
      expect(find.text(StudioControlRules.breakLengthDisabledReason), findsOneWidget);

      // Enabling Inter. Break > 0 restores the stored breakLength (4).
      await tester.pumpWidget(buildFormatting(breakInterval: 4));
      await tester.pump();
      final TextFormField enabledInterLen = tester.widget(
        find.descendant(
          of: find.byKey(const Key('inter_length_number_field')),
          matching: find.byType(TextFormField),
        ),
      );
      expect(enabledInterLen.enabled, isTrue);
      expect(enabledInterLen.controller!.text, '4');
    });

    testWidgets('CollapsibleSection renders statusBadge while preserving exact title Text finder', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CollapsibleSection(
              title: '  5. Note-by-Note Trainer',
              statusBadge: '3/16',
              isExpanded: false,
              onToggle: () {},
              child: const SizedBox.shrink(),
            ),
          ),
        ),
      );

      expect(find.text('  5. Note-by-Note Trainer'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('section_badge_5. Note-by-Note Trainer')), findsOneWidget);
      expect(find.text('3/16'), findsOneWidget);
    });

    testWidgets('NoteTrainerSection requires at least 2 playable notes', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NoteTrainerSection(
              isEnabled: true,
              noteCount: 1,
              totalNotes: 1,
              lickLength: 4,
              onToggleEnabled: (_) {},
              onNoteCountChanged: (_) {},
            ),
          ),
        ),
      );

      final SwitchListTile sw = tester.widget(find.byKey(const Key('note_trainer_switch')));
      expect(sw.onChanged, isNull);
      expect(sw.value, isFalse);
      expect(find.textContaining('need at least 2 notes'), findsOneWidget);
    });

    testWidgets('PlaybackControlBar shows trainer pill, persistent Loop gap, cursor label, and empty tap SnackBar', (tester) async {
      bool badgeTapped = false;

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
              endRests: 4,
              hasRests: true,
              onEndRestsChanged: (_) {},
              onClearRests: () {},
              trainerActiveCount: 3,
              trainerTotalCount: 12,
              onTrainerBadgeTapped: () => badgeTapped = true,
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

      expect(find.text('Trainer: 3 / 12 notes'), findsOneWidget);
      expect(find.byKey(const Key('playback_loop_gap_pill')), findsOneWidget);
      expect(find.text('4'), findsOneWidget);

      await tester.tap(find.byKey(const Key('playback_trainer_status_badge')));
      expect(badgeTapped, isTrue);

      await tester.tap(find.byKey(const Key('playback_save_preset_button')));
      await tester.pump();
      expect(find.text(StudioControlRules.emptySequenceActionReason), findsOneWidget);

      // Verify singleSelectionIsCursor label and GP dynamic loop tooltip.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PlaybackControlBar(
              isPlaying: false,
              isMidiReady: true,
              isLooping: true,
              hasSequence: true,
              hasSelection: true,
              selectionStart: 1,
              selectionEnd: 1,
              singleSelectionIsCursor: true,
              gpLoopMode: LoopMode.all,
              canLoopSelection: false,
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

      expect(find.text('Cursor at Note 2'), findsOneWidget);
      expect(find.byTooltip('Looping the whole song (tap: loop off)'), findsOneWidget);
    });
  });
}
