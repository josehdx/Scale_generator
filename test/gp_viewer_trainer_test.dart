// [atomic:policy_exclusions_stage2]
// [atomic:trainer_gp_viewer_stage2]
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tab_generator/models/gp_beat.dart';
import 'package:tab_generator/models/gp_note.dart';
import 'package:tab_generator/models/gp_score.dart';
import 'package:tab_generator/models/gp_track.dart';
import 'package:tab_generator/models/master_bar_event.dart';
import 'package:tab_generator/screens/gpx_tab_screen.dart';
import 'package:tab_generator/utils/gp_timeline.dart';
import 'package:tab_generator/utils/note_trainer_helper.dart';

GpScore _sampleScore() {
  final beats = [
    GpBeat.rest(duration: 0.25),
    GpBeat.single(const GpNote(stringNum: 6, fretNum: 5, pitch: 45, duration: 0.25)),
    GpBeat.single(const GpNote(stringNum: 6, fretNum: 7, pitch: 47, duration: 0.25)),
    GpBeat.single(const GpNote(stringNum: 6, fretNum: 8, pitch: 48, duration: 0.25)),
    GpBeat.single(const GpNote(stringNum: 5, fretNum: 5, pitch: 50, duration: 0.25)),
    GpBeat.single(const GpNote(stringNum: 5, fretNum: 7, pitch: 52, duration: 0.25)),
  ];
  return GpScore(
    fileName: 'sample.gp',
    filePath: '/tmp/sample.gp',
    title: 'Sample Solo',
    artist: 'Test Artist',
    tempo: 120,
    notesPerMeasure: 6,
    masterBars: const [
      MasterBarEvent(
        barIndex: 0,
        tempo: 120,
        numerator: 6,
        denominator: 16,
        startTick: 0,
        startMs: 0,
        durationMs: 750,
      ),
    ],
    playOrder: const [0],
    tracks: [
      GpTrack(
        id: '0',
        name: 'Lead Guitar',
        beats: beats,
        measureEndIndices: const [5],
        tuning: const [40, 45, 50, 55, 59, 64],
      ),
    ],
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('GpPlaybackPlanner slices exact Note-by-Note Trainer beat range skipping leading rests', () {
    final score = _sampleScore();
    final range = NoteTrainerHelper.fromGpBeats(score.tracks.first.beats);
    expect(range.totalPlayable, 5);
    expect(range.firstPlayableIndex, 1);

    final int trainedEnd = range.endIndexForCount(3);
    expect(trainedEnd, 3);

    final plan = GpPlaybackPlanner.plan(
      score: score,
      mainTrack: 0,
      fromBeat: range.firstPlayableIndex,
      toBeat: trainedEnd,
    );
    final noteOns = plan.events.where((e) => e.type == MidiEventType.noteOn).toList();
    expect(noteOns.map((e) => e.data1).toList(), [45, 47, 48]);
  });

  testWidgets('GpxTabScreen exposes Note-by-Note Trainer, guards GpxSeekBar when enabled, and fires shortcut', (tester) async {
    final signal = ValueNotifier<int>(0);
    bool switchedBack = false;
    addTearDown(signal.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: GpxTabScreen(
          initialScore: _sampleScore(),
          openTrainerSignal: signal,
          onSwitchToStudioTrainer: () => switchedBack = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('  Note-by-Note Trainer'), findsOneWidget);
    expect(
      tester.widget<IgnorePointer>(find.byKey(const Key('gp_seek_bar_guard'))).ignoring,
      isFalse,
    );

    signal.value++;
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('note_trainer_switch')), findsOneWidget);

    await tester.tap(find.byKey(const Key('note_trainer_switch')));
    await tester.pumpAndSettle();

    expect(find.text('  Note-by-Note Trainer (1/5)'), findsOneWidget);
    expect(find.text('Full Track (5)'), findsOneWidget);
    expect(
      tester.widget<IgnorePointer>(find.byKey(const Key('gp_seek_bar_guard'))).ignoring,
      isTrue,
    );

    await tester.tap(find.byKey(const Key('note_trainer_next_button')));
    await tester.pumpAndSettle();

    expect(find.text('  Note-by-Note Trainer (2/5)'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('note_trainer_quick_switch_button')));
    await tester.tap(find.byKey(const Key('note_trainer_quick_switch_button')));
    await tester.pumpAndSettle();

    expect(switchedBack, isTrue);
  });

  testWidgets('GpxTabScreen shows trainer-ready banner when switched before opening a file', (tester) async {
    final signal = ValueNotifier<int>(0);
    bool switchedBack = false;
    addTearDown(signal.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: GpxTabScreen(
          openTrainerSignal: signal,
          onSwitchToStudioTrainer: () => switchedBack = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    signal.value++;
    await tester.pumpAndSettle();

    expect(find.textContaining('Note-by-Note Trainer ready'), findsOneWidget);
    await tester.tap(find.byKey(const Key('gp_empty_back_to_studio_trainer')));
    expect(switchedBack, isTrue);
  });
}
