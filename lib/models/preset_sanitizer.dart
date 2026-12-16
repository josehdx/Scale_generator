// [atomic:patch_stage_a]
import '../utils/direction_rules.dart';
import '../utils/lick_length.dart';
import '../utils/nps_profile.dart';
import 'lick_preset.dart';
import 'param_ranges.dart';
import 'studio_systems.dart';

class PresetValidationIssue {
  final String field;
  final String message;
  final bool autoHealed;

  PresetValidationIssue({
    required this.field,
    required this.message,
    this.autoHealed = true,
  });
}

class PresetSanitizer {
  static (LickPreset healedPreset, List<PresetValidationIssue> issues) validateAndSanitize(LickPreset preset) {
    List<PresetValidationIssue> issues = [];
    
    // 1. The accent pattern has one value per note of the lick (motif tokens,
    //    indices or triplet; 4 otherwise). The time signature does not matter.
    final int tokens = LickLength.countTokens(preset.motifString);
    final int expectedLength = LickLength.of(
      system: preset.system,
      pathway: preset.pathway,
      motifTokens: tokens,
      indexCount: tokens,
    );

    String sanitizedAccent = preset.customAccentString;
    final List<String> currentAccents =
        preset.customAccentString.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    // 2. Accent length mismatch
    if (currentAccents.length != expectedLength) {
      final bool isAuto = LickLength.isAutoAccent(preset.customAccentString);
      if (isAuto) {
        // The automatic pattern simply follows the lick: "1,0,0,0..." with N values.
        sanitizedAccent = LickLength.autoAccent(expectedLength);
      } else {
        // A pattern the user designed keeps its accents: pad with 0 or cut.
        sanitizedAccent = LickLength.resizeAccent(preset.customAccentString, expectedLength);
        issues.add(PresetValidationIssue(
          field: "customAccentString",
          message: "Accent pattern had ${currentAccents.length} values for a lick of $expectedLength notes. Resized to $expectedLength.",
        ));
      }
    }

    // 3. Validate Interval Break sanity
    int sanitizedBreakLength = preset.breakLength;
    if (preset.breakInterval <= 0 && preset.breakLength > 0) {
      sanitizedBreakLength = 0;
    }

    if (issues.isEmpty && sanitizedBreakLength == preset.breakLength && sanitizedAccent == preset.customAccentString) {
      return (preset, []);
    }

    LickPreset healed = LickPreset(
      id: preset.id,
      name: preset.name,
      key: preset.key,
      scale: preset.scale,
      tuning: preset.tuning,
      system: preset.system,
      fragment: preset.fragment,
      customNps: preset.customNps,
      startFret: preset.startFret,
      pathway: preset.pathway,
      direction: preset.direction,
      motifString: preset.motifString,
      rhythm: preset.rhythm,
      customRhythmString: preset.customRhythmString,
      customAccentString: sanitizedAccent,
      manualTabString: preset.manualTabString,
      timeSignature: preset.timeSignature,
      tempo: preset.tempo,
      measuresPerLine: preset.measuresPerLine,
      breakInterval: preset.breakInterval,
      breakLength: sanitizedBreakLength,
      endRests: preset.endRests,
      tabOutput: preset.tabOutput,
      instrumentIndex: preset.instrumentIndex,
      patternMultiplier: preset.patternMultiplier,
      createdAt: preset.createdAt,
    );

    return (healed, issues);
  }

  /// The strings decide which way the run sweeps, so a direction label that
  /// disagrees with them is corrected (the sound of old presets is unchanged;
  /// only the label was wrong).
  static String _directionMatchingStrings(String direction, String fragment, String system) {
    if (system == StudioSystems.singleString) return direction;
    final RegExpMatch? m = RegExp(r'^\s*(\d+)\s*-\s*(\d+)\s*$').firstMatch(fragment);
    if (m == null) return direction;
    return DirectionRules.matching(direction, int.parse(m.group(1)!), int.parse(m.group(2)!));
  }

  static String _healNps(String text) {
    final NpsProfile nps = NpsProfile.parse(text);
    return nps.isValid ? nps.canonical : NpsProfile.defaultCounts.join(',');
  }

  /// Makes a preset that came from disk / import / an old app version safe to
  /// load: every dropdown value must exist in its option list, numbers are
  /// clamped to the ranges the UI offers, and string fields cannot crash the
  /// parsers. Unknown values fall back to the first option / a default.
  static LickPreset sanitizeFields(
    LickPreset p, {
    required Set<String> keys,
    required Set<String> scales,
    required Set<String> tunings,
    required Set<String> systems,
    required Set<String> pathways,
    required Set<String> directions,
    required Set<String> timeSignatures,
    required Set<String> rhythms,
    required Set<int> instrumentIndexes,
  }) {
    String pick(String v, Set<String> options, String fallback) =>
        options.contains(v) ? v : (options.contains(fallback) ? fallback : options.first);

    final String cleanSystem =
        pick(StudioSystems.migrate(p.system), systems, StudioSystems.fretWindow);

    // "start-end" strings (1..6), or a single string number for Single String.
    String fragment = p.fragment;
    if (cleanSystem == StudioSystems.singleString) {
      fragment = (int.tryParse(fragment) ?? 1).clamp(1, 6).toString();
    } else if (fragment.contains('-')) {
      final parts = fragment.split('-');
      final a = (int.tryParse(parts[0].trim()) ?? 6).clamp(1, 6);
      final b = (parts.length > 1 ? (int.tryParse(parts[1].trim()) ?? 1) : 1).clamp(1, 6);
      fragment = "$a-$b";
    }

    return p.copyWith(
      key: pick(p.key, keys, "C"),
      scale: pick(p.scale, scales, "Minor Pentatonic"),
      tuning: pick(p.tuning, tunings, "Standard E"),
      system: cleanSystem,
      pathway: pick(p.pathway, pathways, "Straight Linear"),
      direction: _directionMatchingStrings(pick(p.direction, directions, "Ascend -> Descend"), fragment, cleanSystem),
      timeSignature: pick(p.timeSignature, timeSignatures, "Auto"),
      rhythm: pick(p.rhythm, rhythms, "Straight 16ths"),
      fragment: fragment,
      tempo: ParamRanges.tempo.clamp(p.tempo),
      startFret: ParamRanges.startFret.clamp(p.startFret),
      measuresPerLine: ParamRanges.measuresPerLine.clamp(p.measuresPerLine),
      breakInterval: ParamRanges.breakInterval.clamp(p.breakInterval),
      breakLength: ParamRanges.breakLength.clamp(p.breakLength),
      endRests: ParamRanges.endRests.clamp(p.endRests),
      patternMultiplier: ParamRanges.patternMultiplier.clamp(p.patternMultiplier),
      instrumentIndex: instrumentIndexes.contains(p.instrumentIndex) ? p.instrumentIndex : instrumentIndexes.first,
      // Canonical "a,b,c,d,e,f" (string 1 to 6); an invalid text becomes plain 3 per string.
      customNps: _healNps(p.customNps),
      customAccentString: p.customAccentString.trim().isEmpty ? "1,0,0,0" : p.customAccentString,
      customRhythmString: p.customRhythmString.trim().isEmpty ? "16,16,8" : p.customRhythmString,
    );
  }
}
