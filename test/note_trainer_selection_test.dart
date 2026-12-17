// [atomic:trainer_selection_stage1]
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/models/gp_beat.dart';
import 'package:tab_generator/models/gp_note.dart';
import 'package:tab_generator/utils/note_trainer_helper.dart';
import 'package:tab_generator/widgets/interactive_tab_display.dart';
import 'package:tab_generator/widgets/studio/note_trainer_section.dart';

void main() {
  group('NoteTrainerHelper', () {
    test('fromStudioSequence scopes to selected group and skips internal rests', () {
      // indices: 0,1,2 playable; 3 rest; 4,5,6 playable; 7,8 rests
      final seq = [
        [6, 5],
        [6, 8],
        [5, 5],
        [-1, -1],
        [5, 7],
        [4, 5],
        [4, 7],
        [-1, -1],
        [-1, -1],
      ];

      final range = NoteTrainerHelper.fromStudioSequence(
        seq,
        selectionStart: 1,
        selectionEnd: 6,
      );

      expect(range.isSelectionScoped, isTrue);
      expect(range.startIndex, 1);
      expect(range.scopeEndIndex, 6);
      expect(range.playableIndices, [1, 2, 4, 5, 6]);
      expect(range.totalPlayable, 5);
      expect(range.endIndexForCount(1), 1);
      expect(range.endIndexForCount(2), 2);
      expect(range.endIndexForCount(3), 4); // skips rest at index 3
      expect(range.endIndexForCount(5), 6);
      expect(range.endIndexForCount(99), 6); // clamps safely
    });

    test('trimTrailingStudioRests strips trailing loop-gap rests from selection end', () {
      final seq = [
        [6, 5],
        [6, 8],
        [5, 5],
        [-1, -1],
        [-1, -1],
      ];
      expect(NoteTrainerHelper.trimTrailingStudioRests(seq, 0, 4), 2);
      expect(NoteTrainerHelper.trimTrailingStudioRests(seq, 0, 2), 2);
    });

    test('fromGpBeats supports full track, single-beat anchor, and selected group', () {
      final beats = [
        GpBeat.single(const GpNote(stringNum: 6, fretNum: 5)),
        GpBeat.rest(),
        GpBeat.single(const GpNote(stringNum: 6, fretNum: 7)),
        GpBeat.single(const GpNote(stringNum: 5, fretNum: 5)),
        GpBeat.single(const GpNote(stringNum: 5, fretNum: 7)),
      ];

      final full = NoteTrainerHelper.fromGpBeats(beats);
      expect(full.isSelectionScoped, isFalse);
      expect(full.playableIndices, [0, 2, 3, 4]);
      expect(full.endIndexForCount(2), 2);

      final singleAnchor = NoteTrainerHelper.fromGpBeats(
        beats,
        selectionStart: 2,
        selectionEnd: 2,
      );
      expect(singleAnchor.isSelectionScoped, isTrue);
      expect(singleAnchor.playableIndices, [2, 3, 4]);
      expect(singleAnchor.endIndexForCount(2), 3);

      final group = NoteTrainerHelper.fromGpBeats(
        beats,
        selectionStart: 3,
        selectionEnd: 1,
      );
      expect(group.isSelectionScoped, isTrue);
      expect(group.startIndex, 1);
      expect(group.scopeEndIndex, 3);
      expect(group.playableIndices, [2, 3]);
      expect(group.endIndexForCount(1), 2);
      expect(group.endIndexForCount(2), 3);
    });
  });

  group('Selection-aware UI widgets', () {
    testWidgets('NoteTrainerSection renders scopeLabel, Full Group label, and quick switch', (tester) async {
      bool switched = false;
      int? lastCount;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NoteTrainerSection(
              isEnabled: true,
              noteCount: 4,
              totalNotes: 15,
              lickLength: 10,
              scopeLabel: 'Selected group (Notes 11–25)',
              fullButtonLabel: 'Full Group (15)',
              quickSwitchLabel: 'Open in GP Viewer',
              onQuickSwitch: () => switched = true,
              onToggleEnabled: (_) {},
              onNoteCountChanged: (c) => lastCount = c,
            ),
          ),
        ),
      );

      expect(find.text('Selected group (Notes 11–25) — playing 4 of 15 notes'), findsOneWidget);
      expect(find.text('Full Group (15)'), findsOneWidget);

      await tester.tap(find.text('Full Group (15)'));
      expect(lastCount, 15);

      await tester.tap(find.byKey(const Key('note_trainer_quick_switch_button')));
      expect(switched, isTrue);
    });

    testWidgets('InteractiveTabDisplay renders split trainer highlight cleanly inside a selection', (tester) async {
      final beats = [
        GpBeat.single(const GpNote(stringNum: 6, fretNum: 5)),
        GpBeat.single(const GpNote(stringNum: 6, fretNum: 8)),
        GpBeat.single(const GpNote(stringNum: 5, fretNum: 5)),
        GpBeat.single(const GpNote(stringNum: 5, fretNum: 7)),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 260,
              child: InteractiveTabDisplay(
                sequence: beats,
                notesPerMeasure: 4,
                measuresPerLine: 1,
                currentPlayingIndex: -1,
                selectionStart: 0,
                selectionEnd: 3,
                trainerEndIndex: 1,
                tuningStr: 'Standard E',
                onBeatTapped: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.textContaining('5'), findsWidgets);
      expect(find.textContaining('7'), findsWidgets);
    });
  });
}
