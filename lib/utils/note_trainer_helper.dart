// [atomic:ui_honesty_stage5_of_5]
// [atomic:trainer_selection_stage1]
import 'dart:math';

import '../models/gp_beat.dart';

/// Playable note/beat scope used by the Note-by-Note Trainer across both
/// Main Studio and GP Viewer.
class NoteTrainerRange {
  /// Inclusive start index in the full sequence/beat list.
  final int startIndex;

  /// Inclusive end index of the full training scope.
  final int scopeEndIndex;

  /// Indices inside [startIndex..scopeEndIndex] that contain a real note (non-rest).
  final List<int> playableIndices;

  /// True when scoped to a user-selected group or anchor rather than the entire tab/track.
  final bool isSelectionScoped;

  const NoteTrainerRange({
    required this.startIndex,
    required this.scopeEndIndex,
    required this.playableIndices,
    required this.isSelectionScoped,
  });

  int get totalPlayable => playableIndices.length;
  bool get isEmpty => playableIndices.isEmpty;

  /// Clamps [requestedCount] to `1..totalPlayable` (or `1` when empty).
  int clampCount(int requestedCount) =>
      totalPlayable > 0 ? requestedCount.clamp(1, totalPlayable) : 1;

  /// Inclusive end index in the full sequence/beat list for playing [count]
  /// playable items starting at [startIndex]. Returns -1 when empty.
  int endIndexForCount(int count) {
    if (playableIndices.isEmpty) return -1;
    final int clamped = clampCount(count);
    return playableIndices[clamped - 1];
  }

  /// First playable index inside the scope, or [startIndex] if none exist.
  int get firstPlayableIndex =>
      playableIndices.isEmpty ? startIndex : playableIndices.first;
}

/// Exact playback index window for Main Studio (`_playLick`).
class StudioPlaybackSlice {
  final int startIndex;
  final int endIndex;
  final int extraEndRests;

  const StudioPlaybackSlice({
    required this.startIndex,
    required this.endIndex,
    required this.extraEndRests,
  });
}

class NoteTrainerHelper {
  NoteTrainerHelper._();

  static bool isPlayableStudioNote(List<int> note) =>
      note.length >= 2 && note[0] != -1 && note[1] != -1;

  /// Builds a [NoteTrainerRange] for a Main Studio raw sequence (`[string, fret]`).
  /// When [selectionStart] and [selectionEnd] form a multi-item range, scopes
  /// to that selection; otherwise covers the full sequence.
  static NoteTrainerRange fromStudioSequence(
    List<List<int>> sequence, {
    int selectionStart = -1,
    int selectionEnd = -1,
  }) {
    if (sequence.isEmpty) {
      return const NoteTrainerRange(
        startIndex: 0,
        scopeEndIndex: -1,
        playableIndices: [],
        isSelectionScoped: false,
      );
    }

    final bool hasGroup = selectionStart != -1 &&
        selectionEnd != -1 &&
        selectionStart != selectionEnd;
    final int start = hasGroup
        ? min(selectionStart, selectionEnd).clamp(0, sequence.length - 1)
        : 0;
    final int end = hasGroup
        ? max(selectionStart, selectionEnd).clamp(start, sequence.length - 1)
        : sequence.length - 1;

    final List<int> playable = [
      for (int i = start; i <= end; i++)
        if (isPlayableStudioNote(sequence[i])) i,
    ];

    return NoteTrainerRange(
      startIndex: start,
      scopeEndIndex: end,
      playableIndices: playable,
      isSelectionScoped: hasGroup,
    );
  }

  /// Selection-aware scope matching GP Viewer semantics:
  /// - Multi-note range (`selectionStart != selectionEnd`): scopes to that group.
  /// - Single-note anchor (`selectionStart == selectionEnd`): scopes from that
  ///   note through the end of the sequence ("Play from here").
  /// - No selection: covers the entire sequence.
  static NoteTrainerRange fromStudioScope(
    List<List<int>> sequence, {
    int selectionStart = -1,
    int selectionEnd = -1,
  }) {
    if (sequence.isEmpty) {
      return const NoteTrainerRange(
        startIndex: 0,
        scopeEndIndex: -1,
        playableIndices: [],
        isSelectionScoped: false,
      );
    }
    final bool hasSelection = selectionStart != -1 && selectionEnd != -1;
    if (!hasSelection || selectionStart != selectionEnd) {
      return fromStudioSequence(
        sequence,
        selectionStart: selectionStart,
        selectionEnd: selectionEnd,
      );
    }
    final int start = selectionStart.clamp(0, sequence.length - 1);
    final int end = sequence.length - 1;
    final List<int> playable = [
      for (int i = start; i <= end; i++)
        if (isPlayableStudioNote(sequence[i])) i,
    ];
    return NoteTrainerRange(
      startIndex: start,
      scopeEndIndex: end,
      playableIndices: playable,
      isSelectionScoped: true,
    );
  }

  /// Resolves the exact `[startIndex..endIndex]` and trailing silence for Main
  /// Studio playback so single-note selection honestly implements "Play from here"
  /// and full-tab Note-by-Note Trainer slices audio without truncating the tab.
  static StudioPlaybackSlice resolveStudioPlaybackSlice(
    List<List<int>> sequence, {
    required int selectionStart,
    required int selectionEnd,
    required bool isTrainerEnabled,
    required bool isManualMode,
    required int trainerNoteCount,
    required int endRests,
  }) {
    if (sequence.isEmpty) {
      return const StudioPlaybackSlice(startIndex: 0, endIndex: -1, extraEndRests: 0);
    }
    final bool hasSelection = selectionStart != -1 && selectionEnd != -1;
    final bool useTrainer = isTrainerEnabled && !isManualMode;

    if (!hasSelection) {
      if (useTrainer) {
        final NoteTrainerRange range = fromStudioScope(sequence);
        if (range.totalPlayable >= 2) {
          final int trainedEnd = range.endIndexForCount(trainerNoteCount);
          if (trainedEnd >= 0) {
            return StudioPlaybackSlice(
              startIndex: range.firstPlayableIndex,
              endIndex: trainedEnd,
              extraEndRests: endRests,
            );
          }
        }
      }
      return StudioPlaybackSlice(
        startIndex: 0,
        endIndex: sequence.length - 1,
        extraEndRests: 0,
      );
    }

    final int selMin = min(selectionStart, selectionEnd).clamp(0, sequence.length - 1);
    final int selMax = max(selectionStart, selectionEnd).clamp(selMin, sequence.length - 1);

    // Single selected note -> "Play from here" (plays from selMin through the end).
    if (selMin == selMax) {
      if (useTrainer) {
        final NoteTrainerRange range = fromStudioScope(
          sequence,
          selectionStart: selMin,
          selectionEnd: selMax,
        );
        if (range.totalPlayable >= 2) {
          final int trainedEnd = range.endIndexForCount(trainerNoteCount);
          if (trainedEnd >= selMin) {
            return StudioPlaybackSlice(
              startIndex: selMin,
              endIndex: trainedEnd,
              extraEndRests: endRests,
            );
          }
        }
      }
      return StudioPlaybackSlice(
        startIndex: selMin,
        endIndex: sequence.length - 1,
        extraEndRests: 0,
      );
    }

    // Multi-note selected group -> "Play selected group".
    if (useTrainer) {
      final NoteTrainerRange range = fromStudioScope(
        sequence,
        selectionStart: selMin,
        selectionEnd: selMax,
      );
      if (range.totalPlayable >= 2) {
        final int trainedEnd = range.endIndexForCount(trainerNoteCount);
        if (trainedEnd >= selMin) {
          return StudioPlaybackSlice(
            startIndex: selMin,
            endIndex: trainedEnd,
            extraEndRests: endRests,
          );
        }
      }
    }
    return StudioPlaybackSlice(
      startIndex: selMin,
      endIndex: (selMax + endRests).clamp(selMin, sequence.length - 1),
      extraEndRests: 0,
    );
  }

  /// Builds a [NoteTrainerRange] for a GP Viewer [GpBeat] list.
  static NoteTrainerRange fromGpBeats(
    List<GpBeat> beats, {
    int selectionStart = -1,
    int selectionEnd = -1,
  }) {
    if (beats.isEmpty) {
      return const NoteTrainerRange(
        startIndex: 0,
        scopeEndIndex: -1,
        playableIndices: [],
        isSelectionScoped: false,
      );
    }

    final bool hasSelection = selectionStart != -1 && selectionEnd != -1;
    final bool hasGroup = hasSelection && selectionStart != selectionEnd;
    final int start = hasSelection
        ? min(selectionStart, selectionEnd).clamp(0, beats.length - 1)
        : 0;
    final int end = hasGroup
        ? max(selectionStart, selectionEnd).clamp(start, beats.length - 1)
        : beats.length - 1;

    final List<int> playable = [
      for (int i = start; i <= end; i++)
        if (!beats[i].isRest) i,
    ];

    return NoteTrainerRange(
      startIndex: start,
      scopeEndIndex: end,
      playableIndices: playable,
      isSelectionScoped: hasSelection,
    );
  }

  /// Trims trailing rests (`[-1, -1]`) from [endIdx] downward toward [startIdx].
  static int trimTrailingStudioRests(
    List<List<int>> sequence,
    int startIdx,
    int endIdx,
  ) {
    if (sequence.isEmpty) return endIdx;
    int e = endIdx.clamp(0, sequence.length - 1);
    final int s = startIdx.clamp(0, e);
    while (e > s && !isPlayableStudioNote(sequence[e])) {
      e--;
    }
    return e;
  }
}
