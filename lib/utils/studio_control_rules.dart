// [atomic:ui_honesty_stage2_of_4]
// [atomic:ui_honesty_stage1_of_4]
import 'dart:math';

import '../models/scale_catalog.dart';
import '../models/studio_systems.dart';
import 'accent_grouping.dart';
import 'direction_rules.dart';
import 'time_signature.dart';

/// Pure rules for greying out (disabling) Studio options that have no effect
/// or contradict other active selections, plus inline explanation reasons and
/// safe fallback resolvers.
class StudioControlRules {
  StudioControlRules._();

  /// Chromatic contains all 12 pitch classes, so changing Key alters 0 tab notes.
  static bool isKeyEnabled(String scale) => scale != 'Chromatic';

  static String? keyDisabledReason(String scale) => scale == 'Chromatic'
      ? 'Chromatic uses all 12 semitones — Key does not change any generated notes.'
      : null;

  /// 4-note 7th Arpeggios span 3 semitones per note on average (~54 semitones
  /// across 18 notes in 3NPS), overflowing fret 24 even from low frets.
  static Set<String> disabledScalesForSystem(String system) {
    if (StudioSystems.migrate(system) == StudioSystems.threeNps) {
      return ScaleCatalog.arpeggioNames;
    }
    return const <String>{};
  }

  static String? disabledScaleReasonForSystem(String system) {
    if (StudioSystems.migrate(system) == StudioSystems.threeNps) {
      return 'Unavailable in 3NPS (exceeds 4 octaves) — use Fret Window, Custom NPS, or Single String';
    }
    return null;
  }

  static String resolveScaleForSystem({
    required String currentScale,
    required String system,
  }) {
    final Set<String> disabled = disabledScalesForSystem(system);
    return disabled.contains(currentScale) ? 'Minor Pentatonic' : currentScale;
  }

  /// Greys out 3NPS in the System dropdown while a 7th Arpeggio is active.
  static Set<String> disabledSystemsForScale(String scale) {
    if (ScaleCatalog.isArpeggio(scale)) {
      return const {StudioSystems.threeNps};
    }
    return const <String>{};
  }

  static Map<String, String> disabledSystemReasonsForScale(String scale) {
    if (ScaleCatalog.isArpeggio(scale)) {
      return const {StudioSystems.threeNps: 'not for 7th Arpeggios'};
    }
    return const <String, String>{};
  }

  /// Active strings (1..6) that actually contribute notes under [system].
  static Set<int> activeStringsForSystem({
    required String system,
    required int startString,
    required int endString,
    int singleStringTarget = 1,
  }) {
    final String migrated = StudioSystems.migrate(system);
    if (migrated == StudioSystems.manual) {
      return const {1, 2, 3, 4, 5, 6};
    }
    if (migrated == StudioSystems.singleString) {
      return {singleStringTarget.clamp(1, 6)};
    }
    final int lo = min(startString, endString).clamp(1, 6);
    final int hi = max(startString, endString).clamp(lo, 6);
    return {for (int s = lo; s <= hi; s++) s};
  }

  /// Fretboard taps are the sole manual note-entry surface in the Studio UI.
  static bool isFretboardToggleEnabled(String system) =>
      StudioSystems.migrate(system) != StudioSystems.manual;

  static const String fretboardToggleDisabledReason =
      'Fretboard stays visible in Manual Entry because notes are entered by tapping frets.';

  /// Note-by-Note Trainer requires at least 2 playable notes/beats to step.
  static bool isNoteTrainerAvailable(int playableCount) => playableCount >= 2;

  /// GP Viewer seek bar applies to the full song timeline, not a trainer slice.
  static bool isGpSeekEnabled({required bool isTrainerEnabled}) =>
      !isTrainerEnabled;

  static const String gpSeekDisabledReason =
      'Seek bar is disabled while Note-by-Note Trainer is active.';

  /// Export All requires at least 1 saved preset in the library.
  static bool canExportAllPresets(int presetCount) => presetCount > 0;

  /// Sorting requires at least 2 presets to have any effect.
  static bool canSortPresets(int presetCount) => presetCount >= 2;

  /// Accent Grouping options that do not apply under [system] and [timeSignature].
  static Set<String> disabledAccentGroupings({
    required String system,
    required String timeSignature,
  }) {
    final Set<String> disabled = {};
    final String migrated = StudioSystems.migrate(system);
    if (TimeSig.parse(timeSignature) == null) {
      disabled.add(AccentGrouping.timeSigNumerator);
    }
    if (!StudioSystems.isNps(migrated)) {
      disabled.add(AccentGrouping.npsPair);
    }
    if (migrated == StudioSystems.manual) {
      disabled.add(AccentGrouping.autoLick);
    }
    return disabled;
  }

  static Map<String, String> disabledAccentGroupingReasons({
    required String system,
    required String timeSignature,
  }) {
    final Map<String, String> reasons = {};
    final String migrated = StudioSystems.migrate(system);
    if (TimeSig.parse(timeSignature) == null) {
      reasons[AccentGrouping.timeSigNumerator] = 'pick a Time Sig.';
    }
    if (!StudioSystems.isNps(migrated)) {
      reasons[AccentGrouping.npsPair] = '3NPS / Custom NPS only';
    }
    if (migrated == StudioSystems.manual) {
      reasons[AccentGrouping.autoLick] = 'scale systems only';
    }
    return reasons;
  }

  /// Falls back cleanly when [current] becomes disabled.
  static String resolveAccentGrouping({
    required String current,
    required String system,
    required String timeSignature,
  }) {
    final Set<String> disabled = disabledAccentGroupings(
      system: system,
      timeSignature: timeSignature,
    );
    if (!disabled.contains(current)) return current;
    if (!disabled.contains(AccentGrouping.autoLick)) {
      return AccentGrouping.autoLick;
    }
    if (!disabled.contains(AccentGrouping.timeSigNumerator)) {
      return AccentGrouping.timeSigNumerator;
    }
    return AccentGrouping.custom;
  }

  /// Warns when an accent pattern contains raw MIDI velocities 2..19, which
  /// play nearly silent compared to 1 (=127) and 0 (=80).
  static String? lowVelocityAccentNotice(String accentText) {
    final List<int> lowValues = [];
    for (final String raw in accentText.split(',')) {
      final String trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final int? v = int.tryParse(trimmed);
      if (v != null && v >= 2 && v <= 19 && !lowValues.contains(v)) {
        lowValues.add(v);
      }
    }
    if (lowValues.isEmpty) return null;
    return 'Values ${lowValues.join(', ')} are raw MIDI velocities (very quiet). '
        'Use 1 for max accent (127), 0 for normal (80), or 20–127 for custom dynamics.';
  }

  /// Pathways unavailable under the current string range or flattened base-note
  /// count.
  static Set<String> disabledPathways({
    required String system,
    required int startString,
    required int endString,
    int? baseNoteCount,
  }) {
    final String migrated = StudioSystems.migrate(system);
    if (migrated == StudioSystems.manual) return const {};

    final Set<String> disabled = {};
    if (migrated != StudioSystems.singleString && startString == endString) {
      disabled.add('Custom Motif Builder');
    }
    if (baseNoteCount != null) {
      if (baseNoteCount < 4) {
        disabled.add('4-Step 16th');
      }
      if (baseNoteCount < 3) {
        disabled.add('3-Step Triplet');
        disabled.add('Note Skipping');
      }
      if (baseNoteCount < 2 && migrated == StudioSystems.singleString) {
        disabled.add('Custom Motif Builder');
      }
      if (baseNoteCount < 1) {
        disabled.add('Custom Motif Builder');
        disabled.add('Custom Sequence (Indices)');
      }
    }
    return disabled;
  }

  static Map<String, String> disabledPathwayReasons({
    required String system,
    required int startString,
    required int endString,
    int? baseNoteCount,
  }) {
    final String migrated = StudioSystems.migrate(system);
    if (migrated == StudioSystems.manual) return const {};

    final Map<String, String> reasons = {};
    if (migrated != StudioSystems.singleString && startString == endString) {
      reasons['Custom Motif Builder'] = 'needs 2 strings';
    }
    if (baseNoteCount != null) {
      if (baseNoteCount < 4) {
        reasons['4-Step 16th'] = 'needs 4+ notes';
      }
      if (baseNoteCount < 3) {
        reasons['3-Step Triplet'] = 'needs 3+ notes';
        reasons['Note Skipping'] = 'needs 3+ notes';
      }
      if (baseNoteCount < 2 && migrated == StudioSystems.singleString) {
        reasons.putIfAbsent('Custom Motif Builder', () => 'needs 2+ notes');
      }
      if (baseNoteCount < 1) {
        reasons.putIfAbsent('Custom Motif Builder', () => 'no notes in range');
        reasons['Custom Sequence (Indices)'] = 'no notes in range';
      }
    }
    return reasons;
  }

  /// Falls back to Straight Linear when [current] pathway becomes disabled.
  static String resolvePathway({
    required String current,
    required String system,
    required int startString,
    required int endString,
    int? baseNoteCount,
  }) {
    final Set<String> disabled = disabledPathways(
      system: system,
      startString: startString,
      endString: endString,
      baseNoteCount: baseNoteCount,
    );
    return disabled.contains(current) ? 'Straight Linear' : current;
  }

  /// Directions unavailable under the current string range or note count.
  static Set<String> disabledDirections({
    required String system,
    required int startString,
    required int endString,
    int? baseNoteCount,
  }) {
    final String migrated = StudioSystems.migrate(system);
    if (migrated == StudioSystems.manual) return const {};

    final Set<String> disabled = {};
    if (migrated != StudioSystems.singleString && startString == endString) {
      disabled.add(DirectionRules.oneWayDescend);
      disabled.add(DirectionRules.descendAscend);
    }
    if (baseNoteCount != null && baseNoteCount <= 1) {
      disabled.add(DirectionRules.oneWayDescend);
      disabled.add(DirectionRules.ascendDescend);
      disabled.add(DirectionRules.descendAscend);
    }
    return disabled;
  }

  static Map<String, String> disabledDirectionReasons({
    required String system,
    required int startString,
    required int endString,
    int? baseNoteCount,
  }) {
    final String migrated = StudioSystems.migrate(system);
    if (migrated == StudioSystems.manual) return const {};

    final Map<String, String> reasons = {};
    if (migrated != StudioSystems.singleString && startString == endString) {
      reasons[DirectionRules.oneWayDescend] = 'needs 2 strings';
      reasons[DirectionRules.descendAscend] = 'needs 2 strings';
    }
    if (baseNoteCount != null && baseNoteCount <= 1) {
      reasons.putIfAbsent(DirectionRules.oneWayDescend, () => 'needs 2+ notes');
      reasons[DirectionRules.ascendDescend] = 'needs 2+ notes';
      reasons.putIfAbsent(DirectionRules.descendAscend, () => 'needs 2+ notes');
    }
    return reasons;
  }

  /// Flips descending directions to their ascending counterparts when disabled,
  /// or falls back to `One-Way (Ascend)` when round-trips are also disabled.
  static String resolveDirection({
    required String current,
    required String system,
    required int startString,
    required int endString,
    int? baseNoteCount,
  }) {
    final Set<String> disabled = disabledDirections(
      system: system,
      startString: startString,
      endString: endString,
      baseNoteCount: baseNoteCount,
    );
    if (!disabled.contains(current)) return current;
    final String flipped = DirectionRules.flip(current);
    if (!disabled.contains(flipped)) return flipped;
    return DirectionRules.oneWayAscend;
  }

  /// Explanatory hint displayed beneath Pathway / Loop Direction when options
  /// are contextually greyed out.
  static String? pathwaySectionHint({
    required String system,
    required int startString,
    required int endString,
    int? baseNoteCount,
  }) {
    final String migrated = StudioSystems.migrate(system);
    if (migrated == StudioSystems.manual) return null;

    final List<String> reasons = [];
    if (migrated != StudioSystems.singleString && startString == endString) {
      reasons.add(
        'Start and End string are both $startString — 2-string motifs and descending starts require two different strings.',
      );
    }
    if (baseNoteCount != null && baseNoteCount < 4) {
      if (baseNoteCount <= 1) {
        final String noun = baseNoteCount == 1 ? '1 scale note fits' : '0 scale notes fit';
        reasons.add(
          'Only $noun in this range — step sequences and round-trip/descending directions need more notes.',
        );
      } else if (baseNoteCount < 3) {
        reasons.add(
          'Only $baseNoteCount scale notes fit in this range — 3-Step / Note Skipping need at least 3 notes and 4-Step needs 4.',
        );
      } else {
        reasons.add(
          'Only 3 scale notes fit in this range — 4-Step 16th requires at least 4 notes.',
        );
      }
    }
    return reasons.isEmpty ? null : reasons.join(' ');
  }

  /// Inter. Length only has an effect when Inter. Break is greater than 0.
  static bool isBreakLengthEnabled(int breakInterval) => breakInterval > 0;

  static const String breakLengthDisabledReason =
      'Set Inter. Break above 0 first to enable interval pause length.';

  /// Save Preset and Copy Output require at least one generated note/rest.
  static bool canSaveOrCopy(bool hasSequence) => hasSequence;

  static const String emptySequenceActionReason =
      'Generate or add at least one note first.';
}
