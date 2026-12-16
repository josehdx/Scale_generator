// [atomic:patch_stage_d]
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tab_generator/models/gp_beat.dart';
import 'package:tab_generator/models/gp_note.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/models/preset_sanitizer.dart';
import 'package:tab_generator/models/studio_systems.dart';
import 'package:tab_generator/scale_engine.dart';
import 'package:tab_generator/services/gp_writer_service.dart';
import 'package:tab_generator/services/gpx_parser_service.dart';
import 'package:tab_generator/services/midi_service.dart';
import 'package:tab_generator/services/playback_scheduler.dart';
import 'package:tab_generator/services/recent_files_service.dart';
import 'package:tab_generator/utils/gp_timeline.dart';
import 'package:tab_generator/utils/tab_sequence_builder.dart';
import 'package:tab_generator/widgets/interactive_tab_display.dart';
import 'package:tab_generator/widgets/studio/note_trainer_section.dart';

class _NoopSink extends MidiSink {
  @override
  void noteOn(int key, int velocity, int channel) {}

  @override
  void noteOff(int key, int channel) {}

  @override
  void pitchBend(int value, int channel) {}
}

void main() {
  group('Stage A regressions: math, sanitizer, and crash guards', () {
    late ScaleEngine engine;
    late TabSequenceBuilder builder;

    setUp(() {
      engine = ScaleEngine();
      builder = TabSequenceBuilder(engine: engine);
    });

    test('Single String Horizontal clamps out-of-range string fragment without crashing', () {
      final high = LickPreset.fromJson({
        'system': StudioSystems.singleString,
        'fragment': '99',
        'pathway': 'Straight Linear',
        'direction': 'One-Way (Ascend)',
      });
      final low = high.copyWith(fragment: '-4');

      final seqHigh = builder.buildSequenceForPreset(high);
      final seqLow = builder.buildSequenceForPreset(low);

      expect(seqHigh, isNotEmpty);
      expect(seqHigh.every((n) => n[0] == 6), isTrue);
      expect(seqLow, isNotEmpty);
      expect(seqLow.every((n) => n[0] == 1), isTrue);
    });

    test('Single String Horizontal honors round-trip directions and keeps empty motifs empty', () {
      final oneWay = LickPreset.fromJson({
        'key': 'A',
        'scale': 'Minor Pentatonic',
        'system': StudioSystems.singleString,
        'fragment': '6',
        'startFret': 5,
        'pathway': 'Straight Linear',
        'direction': 'One-Way (Ascend)',
        'endRests': 0,
      });
      final roundTrip = oneWay.copyWith(direction: 'Ascend -> Descend');

      final seqOne = builder.buildSequenceForPreset(oneWay);
      final seqRound = builder.buildSequenceForPreset(roundTrip);

      expect(seqRound.length, seqOne.length * 2 - 1);
      expect(seqRound.first, equals(seqOne.first));
      expect(seqRound.last, equals(seqOne.first));

      final emptyMotif = oneWay.copyWith(
        pathway: 'Custom Motif Builder',
        motifString: '',
      );
      expect(builder.buildSequenceForPreset(emptyMotif), isEmpty);
    });

    test('sequenceToBeats and GpWriterService preserve rhythm patterns, manual overrides, and CDATA titles', () {
      final manual = LickPreset.fromJson({
        'name': 'Test ]]> Title',
        'system': StudioSystems.manual,
        'manualTabString': '6:5(8), 5:7(Q), 4:5',
        'rhythm': 'Straight 16ths',
        'endRests': 0,
      });
      final seq = builder.buildSequenceForPreset(manual);
      final beats = builder.sequenceToBeats(seq, rhythmPattern: const ['16th']);

      expect(beats.map((b) => b.duration).toList(), [0.5, 1.0, 0.25]);

      final xml = GpWriterService.buildGpifXml(manual, seq, builder);
      final parsed = GpxParserService.parseGpifXml(xml);
      expect(parsed.title, 'Test ]]> Title');
      expect(
        parsed.tracks.first.beats.take(3).map((b) => b.duration).toList(),
        [0.5, 1.0, 0.25],
      );
    });

    test('PresetSanitizer migrates legacy system before healing fragment and GpPlaybackPlanner clamps mainTrack', () {
      final raw = LickPreset.fromJson({
        'system': StudioSystems.legacyBox,
        'fragment': '1-6',
        'direction': 'One-Way (Ascend)',
      });
      final healed = PresetSanitizer.sanitizeFields(
        raw,
        keys: engine.noteMap.keys.toSet(),
        scales: engine.scaleFormulas.keys.toSet(),
        tunings: engine.tunings.keys.toSet(),
        systems: {StudioSystems.fretWindow, StudioSystems.singleString},
        pathways: {'Straight Linear'},
        directions: {'One-Way (Ascend)', 'One-Way (Descend)'},
        timeSignatures: {'Auto'},
        rhythms: {'Straight 16ths'},
        instrumentIndexes: {27},
      );
      expect(healed.system, StudioSystems.fretWindow);
      expect(healed.direction, 'One-Way (Descend)');

      final xml = GpWriterService.buildGpifXml(healed, builder.buildSequenceForPreset(healed), builder);
      final score = GpxParserService.parseGpifXml(xml);
      final plan = GpPlaybackPlanner.plan(score: score, mainTrack: 99);
      expect(plan.events, isNotEmpty);
    });

    testWidgets('InteractiveTabDisplay handles zero notesPerMeasure and measuresPerLine safely', (tester) async {
      final beats = [
        GpBeat.single(const GpNote(stringNum: 6, fretNum: 5)),
        GpBeat.single(const GpNote(stringNum: 5, fretNum: 7)),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 260,
              child: InteractiveTabDisplay(
                sequence: beats,
                notesPerMeasure: 0,
                measuresPerLine: 0,
                currentPlayingIndex: -1,
                selectionStart: -1,
                selectionEnd: -1,
                tuningStr: 'Standard E',
                onBeatTapped: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(find.textContaining('5'), findsWidgets);
    });
  });

  group('Stage B & C regressions: scheduler, MIDI coordination, trainer, and file I/O', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('PlaybackScheduler resets stopwatch across runs and guards negative durationMs', () async {
      final scheduler = PlaybackScheduler(_NoopSink());
      const events = [
        ScheduledMidiEvent(
          timeMs: 0,
          type: MidiEventType.noteOn,
          channel: 0,
          data1: 60,
          data2: 100,
          trackIndex: 0,
          beatIndex: 0,
          isMainTrack: true,
          noteId: 1,
        ),
        ScheduledMidiEvent(
          timeMs: 120,
          type: MidiEventType.noteOff,
          channel: 0,
          data1: 60,
          trackIndex: 0,
          beatIndex: 0,
          isMainTrack: true,
          noteId: 1,
        ),
      ];

      await scheduler.start(events: events, durationMs: 120, warmUp: Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      scheduler.stop();
      expect(scheduler.positionMs, 0.0);

      scheduler.load(events: events, durationMs: -50);
      scheduler.seekMs(25);
      expect(scheduler.positionMs, 0.0);
      scheduler.dispose();
    });

    test('MidiService stopAllPlayback notifies other screens while skipping the active caller', () {
      final midi = MidiService();
      int stoppedA = 0;
      int stoppedB = 0;
      void listenerA() => stoppedA++;
      void listenerB() => stoppedB++;

      midi.registerStopListener(listenerA);
      midi.registerStopListener(listenerB);
      addTearDown(() {
        midi.unregisterStopListener(listenerA);
        midi.unregisterStopListener(listenerB);
      });

      midi.stopAllPlayback(except: listenerA);
      expect(stoppedA, 0);
      expect(stoppedB, 1);

      midi.stopAllPlayback();
      expect(stoppedA, 1);
      expect(stoppedB, 2);
    });

    test('TabSequenceBuilder tracks lastFullPlayableCount in one pass and RecentFilesService strips paths', () async {
      final builder = TabSequenceBuilder(engine: ScaleEngine());
      final preset = LickPreset.fromJson({
        'key': 'C',
        'scale': 'Minor Pentatonic',
        'system': StudioSystems.fretWindow,
        'fragment': '6-1',
        'startFret': 8,
        'pathway': 'Custom Motif Builder',
        'direction': 'Ascend -> Descend',
        'motifString': 'L2,L1,L2,H1,H2,H1,L2,L1,L2,L1',
        'endRests': 2,
      });

      final sliced = builder.buildSequenceForPreset(preset, maxNotes: 4);
      expect(builder.lastFullPlayableCount, 100);
      expect(sliced.length, 6); // 4 notes + 2 end rests

      final list = await RecentFilesService.add(const [], 'nested/dir/MySong.gp', '/tmp/MySong.gp');
      expect(list.single['name'], 'MySong.gp');
    });

    testWidgets('NoteTrainerSection steps notes and deduplicates unchanged slider ticks', (tester) async {
      final List<int> stepped = [];
      final List<int> slid = [];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NoteTrainerSection(
              isEnabled: true,
              noteCount: 3,
              totalNotes: 10,
              lickLength: 5,
              onToggleEnabled: (_) {},
              onNoteCountChanged: stepped.add,
              onSliderChanged: slid.add,
            ),
          ),
        ),
      );

      expect(find.textContaining('Playing 3 of 10 notes (Lick 1, note 3/5)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('note_trainer_next_button')));
      expect(stepped, [4]);

      final Slider slider = tester.widget<Slider>(find.byKey(const Key('note_trainer_slider')));
      slider.onChanged!(3.1); // rounds to 3 (same as safeCount) -> suppressed
      slider.onChanged!(6.8); // rounds to 7 -> emitted
      expect(slid, [7]);
    });
  });
}
