// [atomic:ui_honesty_stage4_of_5]
// [atomic:ui_honesty_stage3_of_5]
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tab_generator/models/gp_beat.dart';
import 'package:tab_generator/models/gp_note.dart';
import 'package:tab_generator/models/gp_score.dart';
import 'package:tab_generator/models/gp_track.dart';
import 'package:tab_generator/models/lick_preset.dart';
import 'package:tab_generator/models/master_bar_event.dart';
import 'package:tab_generator/screens/gpx_tab_screen.dart';
import 'package:tab_generator/screens/saved_presets_screen.dart';
import 'package:tab_generator/utils/studio_control_rules.dart';

GpScore _twoTrackScore() {
  final beats = [
    GpBeat.single(const GpNote(stringNum: 6, fretNum: 5, pitch: 45, duration: 0.25)),
    GpBeat.single(const GpNote(stringNum: 6, fretNum: 7, pitch: 47, duration: 0.25)),
    GpBeat.single(const GpNote(stringNum: 6, fretNum: 8, pitch: 48, duration: 0.25)),
    GpBeat.single(const GpNote(stringNum: 5, fretNum: 5, pitch: 50, duration: 0.25)),
  ];
  return GpScore(
    fileName: 'duet.gp',
    filePath: '/tmp/duet.gp',
    title: 'Duet Etude',
    artist: 'Studio',
    tempo: 120,
    notesPerMeasure: 4,
    masterBars: const [
      MasterBarEvent(
        barIndex: 0,
        tempo: 120,
        numerator: 4,
        denominator: 16,
        startTick: 0,
        startMs: 0,
        durationMs: 500,
      ),
    ],
    playOrder: const [0],
    tracks: [
      GpTrack(
        id: '0',
        name: 'Lead Guitar',
        beats: beats,
        measureEndIndices: const [3],
        tuning: const [40, 45, 50, 55, 59, 64],
      ),
      GpTrack(
        id: '1',
        name: 'Rhythm Guitar',
        beats: beats,
        measureEndIndices: const [3],
        tuning: const [40, 45, 50, 55, 59, 64],
      ),
    ],
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Stage 3/5 GP Viewer UI Honesty', () {
    testWidgets('GpxTabScreen shows muted-track banner and unmutes in one tap', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: GpxTabScreen(
            initialScore: _twoTrackScore(),
            initialMutedTracks: const {0, 1},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('gp_muted_track_banner')), findsOneWidget);
      expect(find.textContaining('All tracks are muted'), findsOneWidget);

      await tester.tap(find.byKey(const Key('gp_unmute_tracks_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('gp_muted_track_banner')), findsNothing);
    });

    testWidgets('GpxTabScreen explains locked seek bar on tap and shows collapsed trainer pill', (tester) async {
      final signal = ValueNotifier<int>(0);
      addTearDown(signal.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: GpxTabScreen(
            initialScore: _twoTrackScore(),
            openTrainerSignal: signal,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Expand and enable trainer.
      signal.value++;
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note_trainer_switch')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<IgnorePointer>(find.byKey(const Key('gp_seek_bar_guard'))).ignoring,
        isTrue,
      );

      // Tapping the locked seek bar wrapper explains why it is disabled.
      await tester.tap(find.byKey(const Key('gp_seek_bar_tap_guard')));
      await tester.pump();
      expect(find.text(StudioControlRules.gpSeekDisabledReason), findsOneWidget);

      // Dismiss the SnackBar before tapping controls near the bottom edge.
      ScaffoldMessenger.of(tester.element(find.byType(GpxTabScreen))).clearSnackBars();
      await tester.pumpAndSettle();

      // Collapse the trainer section: transport bar shows Trainer pill so it isn't hidden.
      await tester.tap(find.text('  Note-by-Note Trainer (1/4)'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('playback_trainer_status_badge')), findsOneWidget);
      expect(find.text('Trainer: 1 / 4 beats'), findsOneWidget);

      // Tapping the pill re-expands the trainer section.
      await tester.tap(find.byKey(const Key('playback_trainer_status_badge')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('note_trainer_switch')), findsOneWidget);
    });

    testWidgets('GpxTabScreen skips Loop Selection without selection and keeps Loop gap visible after deselect', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: GpxTabScreen(initialScore: _twoTrackScore()),
        ),
      );
      await tester.pumpAndSettle();

      // No selection: loop cycles Off -> Loop All -> Off (never Loop Selection).
      await tester.tap(find.byTooltip('Loop off (tap: loop the whole song)'));
      await tester.pumpAndSettle();
      expect(find.text('  Loop All'), findsOneWidget);
      expect(find.byTooltip('Looping the whole song (tap: loop off)'), findsOneWidget);

      await tester.tap(find.byTooltip('Looping the whole song (tap: loop off)'));
      await tester.pumpAndSettle();
      expect(find.text('  Loop All'), findsNothing);
      expect(find.text('  Loop Selection'), findsNothing);

      // Select beat 0, increment Loop gap to 1, then clear selection: Loop gap stays visible & clearable.
      await tester.tap(find.byKey(const ValueKey<String>('tab_beat_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('playback_more_rests_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('playback_loop_gap_pill')), findsOneWidget);

      await tester.tap(find.byTooltip('Clear selection'));
      await tester.pumpAndSettle();

      // Still visible after clearing selection, and cleared by tapping the clear-rests cross.
      expect(find.byKey(const Key('playback_loop_gap_pill')), findsOneWidget);
      await tester.tap(find.byKey(const Key('playback_clear_rests_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('playback_loop_gap_pill')), findsNothing);
    });
  });

  group('Stage 3/5 Saved Presets UI Honesty', () {
    testWidgets('SavedPresetsScreen disables Export All on empty library and explains on tap', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SavedPresetsScreen(
              savedPresets: const [],
              isPreviewPlaying: false,
              isPreviewLooping: false,
              onPlayPreview: (_) {},
              onStopPreview: () {},
              onTogglePreviewLoop: () {},
              onLoadPreset: (_) {},
              onDeletePresets: (_) {},
              onRenamePreset: (_, __) {},
              onExportPresets: (_) {},
              onReorderPresets: (_, __) {},
              onImport: () {},
            ),
          ),
        ),
      );

      final Finder exportAllFinder = find.byKey(const Key('saved_presets_export_all_button'));
      expect(tester.widget<ButtonStyleButton>(exportAllFinder).onPressed, isNull);

      await tester.tap(exportAllFinder);
      await tester.pump();
      expect(find.text('Save or import a preset first to export.'), findsOneWidget);
    });

    testWidgets('SavedPresetsScreen scopes Play/Next/Prev strictly to search results', (tester) async {
      final presets = [
        LickPreset.fromJson({'id': '1', 'name': 'Blues Box A', 'createdAt': '2026-01-01T10:00:00Z'}),
        LickPreset.fromJson({'id': '2', 'name': 'E Harmonic Shred', 'createdAt': '2026-01-02T10:00:00Z'}),
        LickPreset.fromJson({'id': '3', 'name': 'A Harmonic Sweep', 'createdAt': '2026-01-03T10:00:00Z'}),
      ];
      final List<String> playedIds = [];
      String? activeId;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return MaterialApp(
              home: Scaffold(
                body: SavedPresetsScreen(
                  savedPresets: presets,
                  activePreviewId: activeId,
                  isPreviewPlaying: false,
                  isPreviewLooping: false,
                  onPlayPreview: (p) {
                    playedIds.add(p.id);
                    setState(() => activeId = p.id);
                  },
                  onStopPreview: () {},
                  onTogglePreviewLoop: () {},
                  onLoadPreset: (_) {},
                  onDeletePresets: (_) {},
                  onRenamePreset: (_, __) {},
                  onExportPresets: (_) {},
                  onReorderPresets: (_, __) {},
                  onImport: () {},
                ),
              ),
            );
          },
        ),
      );

      await tester.enterText(find.byKey(const Key('saved_presets_search_field')), 'Harmonic');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('saved_presets_play_preview_button')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('saved_presets_next_button')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('saved_presets_next_button')));
      await tester.pump();

      expect(playedIds, ['2', '3', '2']);

      await tester.enterText(find.byKey(const Key('saved_presets_search_field')), 'Shred');
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(find.byKey(const Key('saved_presets_prev_button'))).onPressed, isNull);
      expect(tester.widget<IconButton>(find.byKey(const Key('saved_presets_next_button'))).onPressed, isNull);
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('saved_presets_play_preview_button'))).onPressed,
        isNotNull,
      );

      await tester.enterText(find.byKey(const Key('saved_presets_search_field')), 'zzz_none');
      await tester.pumpAndSettle();
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('saved_presets_play_preview_button'))).onPressed,
        isNull,
      );
    });
  });
}
