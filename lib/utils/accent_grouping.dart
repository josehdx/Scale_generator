// [atomic:ui_honesty_stage1_of_4]
// [atomic:option4_stage1_accent_grouping]
import '../models/studio_systems.dart';
import 'lick_length.dart';
import 'nps_profile.dart';
import 'time_signature.dart';

/// Controls how the studio chooses the automatic Accent Pattern length.
class AccentGrouping {
  AccentGrouping._();

  static const String autoLick = 'Auto (Lick)';
  static const String timeSigNumerator = 'Time Sig. Numerator';
  static const String npsPair = 'NPS Pair';
  static const String custom = 'Custom';

  static const List<String> all = [
    autoLick,
    timeSigNumerator,
    npsPair,
    custom,
  ];

  static final Set<String> allSet = all.toSet();

  static (int, int) _parseStringRange(String fragment) {
    if (fragment.contains('-') && !fragment.contains('Strings')) {
      final List<String> parts = fragment.split('-');
      final int st = (int.tryParse(parts[0].trim()) ?? 6).clamp(1, 6);
      final int en = (parts.length > 1 ? (int.tryParse(parts[1].trim()) ?? 1) : 1).clamp(1, 6);
      return (st, en);
    }
    return (6, 1);
  }

  /// Note count of the first 2-string pair for NPS systems, or null when the
  /// active system does not use a notes-per-string profile.
  static int? npsPairNotes({
    required String system,
    required String customNps,
    required int startString,
    required int endString,
  }) {
    final String migrated = StudioSystems.migrate(system);
    if (!StudioSystems.isNps(migrated)) return null;

    final int st = startString.clamp(1, 6);
    final int en = endString.clamp(1, 6);
    final List<int> counts = migrated == StudioSystems.threeNps
        ? const [3, 3, 3, 3, 3, 3]
        : NpsProfile.parse(customNps).counts;

    if (st == en) {
      final int single = counts[st - 1];
      return single > 0 ? single : null;
    }
    final int second = st > en ? st - 1 : st + 1;
    final int sum = counts[st - 1] + counts[second - 1];
    return sum > 0 ? sum : null;
  }

  /// Target accent cycle length for the given settings, or `null` when
  /// [mode] is [custom] (or [autoLick] on Manual Entry, where no pathway lick
  /// cycle exists).
  static int? targetLength({
    required String mode,
    required String system,
    required String pathway,
    required int motifTokens,
    required int indexCount,
    required String timeSignature,
    required String customNps,
    required int startString,
    required int endString,
  }) {
    if (mode == custom) return null;
    if (StudioSystems.migrate(system) == StudioSystems.manual && mode == autoLick) {
      return null;
    }

    final int lickLen = LickLength.of(
      system: system,
      pathway: pathway,
      motifTokens: motifTokens,
      indexCount: indexCount,
    );

    if (mode == timeSigNumerator) {
      final TimeSig? sig = TimeSig.parse(timeSignature);
      if (sig != null && sig.numerator > 0) return sig.numerator;
      return lickLen;
    }

    if (mode == npsPair) {
      return npsPairNotes(
            system: system,
            customNps: customNps,
            startString: startString,
            endString: endString,
          ) ??
          lickLen;
    }

    return lickLen;
  }

  /// Convenience helper for saved presets (reads string bounds from [fragment]).
  static int? targetLengthFromFragment({
    required String mode,
    required String system,
    required String pathway,
    required String motifString,
    required String timeSignature,
    required String customNps,
    required String fragment,
  }) {
    final int tokens = LickLength.countTokens(motifString);
    final (int, int) range = _parseStringRange(fragment);
    return targetLength(
      mode: mode,
      system: system,
      pathway: pathway,
      motifTokens: tokens,
      indexCount: tokens,
      timeSignature: timeSignature,
      customNps: customNps,
      startString: range.$1,
      endString: range.$2,
    );
  }

  /// Short human-readable explanation shown under the Accent Grouping control.
  static String describe({
    required String mode,
    required int? length,
    required String timeSignature,
    required String system,
  }) {
    if (mode == custom) {
      if (StudioSystems.migrate(system) == StudioSystems.manual) {
        return 'Manual Entry has no pathway lick cycle — keeping your typed accent pattern as entered.';
      }
      return 'Custom length: your typed accent pattern is kept as entered (not auto-resized).';
    }
    final int n = length ?? LickLength.defaultNotes;
    if (mode == timeSigNumerator) {
      final TimeSig? sig = TimeSig.parse(timeSignature);
      if (sig != null) {
        return 'Auto-filling $n steps from Time Sig. ${sig.label} (1 followed by ${n - 1} zeros). Editing switches to Custom.';
      }
      return 'Time Sig. is Auto; falling back to lick length ($n steps). Pick e.g. 7/4 or 7/8 to inherit.';
    }
    if (mode == npsPair) {
      if (StudioSystems.isNps(StudioSystems.migrate(system))) {
        return 'Auto-filling $n steps from the first 2-string NPS pair. Editing switches to Custom.';
      }
      return 'NPS Pair applies to 3NPS / Custom NPS; falling back to lick length ($n steps).';
    }
    return 'Auto-filling $n steps from the active lick length. Editing switches to Custom.';
  }
}
