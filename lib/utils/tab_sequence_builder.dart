// [atomic:ui_honesty_stage5_of_5]
// [atomic:ui_honesty_stage1_of_4]
// [atomic:patch_stage_c]
// [atomic:patch_stage_a]
import 'dart:math';
import '../models/gp_beat.dart';
import '../models/gp_note.dart';
import '../models/lick_preset.dart';
import '../models/studio_systems.dart';
import '../scale_engine.dart';
import 'lick_length.dart';
import 'nps_profile.dart';
import 'time_signature.dart';

/// Pure-Dart utility for the studio: note sequences, rhythms and accents.
/// (The Guitar Pro timeline lives in gp_timeline.dart.)
/// See [TabSequenceBuilder.analyzeMotif].
class MotifInfo {
  /// Most notes any string in the range has (how many Low / High notes exist).
  final int maxNotes;

  /// Most notes any Low-side string in the active string pairs has.
  final int maxLowNotes;

  /// Most notes any High-side string in the active string pairs has.
  final int maxHighNotes;

  /// Clamping of the typed motif; null unless the motif pathway is selected.
  final MotifFit? fit;

  const MotifInfo(
    this.maxNotes,
    this.fit, {
    int? maxLowNotes,
    int? maxHighNotes,
  })  : maxLowNotes = maxLowNotes ?? maxNotes,
        maxHighNotes = maxHighNotes ?? maxNotes;
}

class TabSequenceBuilder {
  final ScaleEngine engine;
  TabSequenceBuilder({required this.engine});

  static double roundMs(double ms) {
    return (ms * 10).round() / 10.0;
  }

  bool isAutoAccent(String accentStr) => accentStr.toLowerCase().contains("auto");

  List<int> parseAccentPattern(String accentStr) {
    if (accentStr.isEmpty) return [127];
    // Blank entries (a trailing comma) are ignored: they used to add an extra "normal" accent.
    List<String> parts = accentStr.split(',').where((String s) => s.trim().isNotEmpty).toList();
    List<int> accents = [];
    for (String p in parts) {
      if (p.trim() == "1") {
        accents.add(127);
      } else if (p.trim() == "0") {
        accents.add(80);
      } else {
        int? v = int.tryParse(p.trim());
        accents.add(v != null ? v.clamp(0, 127) : 80);
      }
    }
    if (accents.isEmpty) accents = [127];
    return accents;
  }

  /// Note value for a custom rhythm token: 4 quarter, 8 eighth, 16 sixteenth,
  /// 32 thirty-second. Anything else is treated as a 16th (the field warns).
  static String rhythmNameForToken(String token) {
    switch (token.trim()) {
      case "4":
        return "Quarter";
      case "8":
        return "8th";
      case "32":
        return "32nd";
      default:
        return "16th";
    }
  }

  List<String> parsePatternString(String patternName, {String? customRhythmOverride}) {
    if (patternName == "Custom Pattern" && customRhythmOverride != null && customRhythmOverride.isNotEmpty) {
      // Blank entries (a trailing comma) are ignored: they used to add a phantom 16th.
      final List<String> tokens = customRhythmOverride.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      if (tokens.isNotEmpty) return tokens.map(rhythmNameForToken).toList();
    }
    switch (patternName) {
      case "Straight 16ths":
        return ["16th"];
      case "Straight 8ths":
        return ["8th"];
      case "Gallop (8-16-16)":
        return ["8th", "16th", "16th"];
      case "Reverse Gallop (16-16-8)":
        return ["16th", "16th", "8th"];
      case "Syncopated (16-8-16)":
        return ["16th", "8th", "16th"];
      default:
        return ["16th"];
    }
  }

  static final RegExp _manualNote = RegExp(r'^(\d+)\s*:\s*(\d+)\s*(?:\(\s*([8qQ])\s*\))?$');
  static final RegExp _manualRest = RegExp(r'^r\s*(?:\(\s*([8qQ])\s*\))?$', caseSensitive: false);

  /// 0 = pattern default (16th), 1 = eighth, 2 = quarter.
  static int _durationCode(String? marker) => marker == null ? 0 : (marker == '8' ? 1 : 2);

  /// Beats of a per-note duration code (null = use the rhythm pattern).
  static double? durationCodeToBeats(int code) => code == 1 ? 0.5 : (code == 2 ? 1.0 : null);

  /// The comma separated tokens of a manual tab, exactly as
  /// [parseManualTab] counts them (blank entries ignored).
  static List<String> manualTokens(String input) =>
      input.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  /// Parses manual entry text such as `6:5, 6:8(8), r, 5:7+4:7`.
  List<List<int>> parseManualTab(String input) {
    final List<List<int>> sequence = [];
    final List<String> tokens = manualTokens(input);
    for (int t = 0; t < tokens.length; t++) {
      final String p = tokens[t];
      final RegExpMatch? rest = _manualRest.firstMatch(p);
      if (rest != null) {
        sequence.add([-1, -1, _durationCode(rest.group(1)), t]);
        continue;
      }
      final List<String> noteTokens = (p.contains('+') || p.contains('/')) ? p.split(RegExp(r'[+/]')) : [p];
      for (final String token in noteTokens) {
        final RegExpMatch? m = _manualNote.firstMatch(token.trim());
        if (m == null) continue;
        final int s = int.parse(m.group(1)!);
        final int f = int.parse(m.group(2)!);
        if (s >= 1 && s <= 6 && f >= 0 && f <= 24) {
          sequence.add([s, f, _durationCode(m.group(3)), t]);
        }
      }
    }
    return sequence;
  }

  List<GpBeat> sequenceToBeats(
    List<List<int>> sequence, {
    double defaultDuration = 0.25,
    List<String>? rhythmPattern,
  }) {
    return List<GpBeat>.generate(sequence.length, (int i) {
      final List<int> note = sequence[i];
      final double patternDur = (rhythmPattern != null && rhythmPattern.isNotEmpty)
          ? _beatsOf(rhythmPattern[i % rhythmPattern.length])
          : defaultDuration;
      final double dur = (note.length > 2 ? durationCodeToBeats(note[2]) : null) ?? patternDur;
      if (note[0] == -1 || note[1] == -1) {
        return GpBeat.rest(duration: dur);
      }
      return GpBeat.single(
        GpNote(stringNum: note[0], fretNum: note[1], duration: dur),
        duration: dur,
      );
    });
  }

  List<List<int>> _applyPatternMultiplier(List<List<int>> sequence, LickPreset preset) {
    if (preset.patternMultiplier <= 1 || sequence.isEmpty) return sequence;

    final int tokens = LickLength.countTokens(preset.motifString);
    final int chunkSize = LickLength.of(
      system: preset.system,
      pathway: preset.pathway,
      motifTokens: tokens,
      indexCount: tokens,
    );

    List<List<int>> multiplied = [];
    for (int i = 0; i < sequence.length; i += chunkSize) {
      List<List<int>> chunk = sequence.sublist(i, min(i + chunkSize, sequence.length));
      for (int m = 0; m < preset.patternMultiplier; m++) {
        multiplied.addAll(chunk);
      }
    }
    return multiplied;
  }

  /// Notes in one bar when the time signature is "Auto" and the pathway defines
  /// a cycle (motif / triplet / index sequence); null otherwise.
  int? autoBarNotes(LickPreset p) {
    if (p.timeSignature != "Auto" || p.system == StudioSystems.manual) return null;
    if (p.pathway == "3-Step Triplet") return 3;
    if (p.pathway == "Custom Motif Builder" || p.pathway == "Custom Sequence (Indices)") {
      final int n = LickLength.countTokens(p.motifString);
      return n > 0 ? n : null;
    }
    return null;
  }

  /// The ASCII tab text for [sequence] (what Copy puts on the clipboard).
  String renderTab(LickPreset p, List<List<int>> sequence) {
    final List<String> pattern = parsePatternString(p.rhythm, customRhythmOverride: p.customRhythmString);
    final int? autoNotes = autoBarNotes(p);
    return engine.renderAsciiTab(
      sequence,
      notesPerMeasure: calculateNotesPerMeasure(p.timeSignature, p.rhythm, customRhythm: p.customRhythmString, autoNotes: autoNotes),
      rhythmLabel: p.rhythm,
      nps: notesPerSecond(p.tempo, pattern).toStringAsFixed(1),
      measuresPerSystem: p.measuresPerLine <= 0 ? 999 : p.measuresPerLine,
      tempo: p.tempo,
      timeSignatureLabel: TimeSig.parse(p.timeSignature)?.label ??
          (autoNotes != null ? "$autoNotes notes per bar" : null),
    );
  }

  /// Number of notes the last built run offered to "Custom Sequence (Indices)".
  int lastBaseNoteCount = 0;

  /// Flattened base scale note count in the active string/fret range across
  /// all scale systems (including when Custom Motif Builder is active).
  int lastFlattenedNoteCount = 0;

  /// Full playable note count of the last scale-based run (after X Pattern
  /// multiplier, before Note-by-Note Trainer maxNotes slicing, breaks or rests).
  int lastFullPlayableCount = 0;

  /// Exact frets per string (`stringNum -> Set<fretNum>`) inside the active
  /// scale generation zone of the last [buildSequenceForPreset] run.
  Map<int, Set<int>> lastActiveBoxFrets = const {};

  /// What the motif builder has to work with for [preset], including separate
  /// Low-side and High-side string capacities so asymmetric NPS profiles grey
  /// out unreachable chips honestly.
  MotifInfo? analyzeMotif(LickPreset preset) {
    if (preset.system == StudioSystems.manual) return null;
    engine.setTuning(preset.tuning);
    final bool single = preset.system == StudioSystems.singleString;
    final (int, int) range = _stringRange(preset);
    final List<int> targets = single
        ? [(int.tryParse(preset.fragment) ?? 1).clamp(1, 6)]
        : [for (int s = min(range.$1, range.$2); s <= max(range.$1, range.$2); s++) s];

    final Map<int, List<int>> box;
    if (single) {
      box = engine.getScaleNotesSingleString(preset.key, preset.scale, preset.startFret, targets.first);
    } else if (preset.system == StudioSystems.threeNps) {
      box = engine.getScaleNotes3NPS(preset.key, preset.scale, preset.startFret, List<int>.of(targets));
    } else if (preset.system == StudioSystems.customNps) {
      box = engine.getScaleNotesCustomNPS(
          preset.key, preset.scale, preset.startFret, List<int>.of(targets), NpsProfile.parse(preset.customNps).counts);
    } else {
      box = engine.getScaleNotesBox(preset.key, preset.scale, preset.startFret, List<int>.of(targets));
    }

    int maxNotes = 0;
    for (final int s in targets) {
      maxNotes = max(maxNotes, (box[s] ?? const <int>[]).length);
    }

    int maxLowNotes = maxNotes;
    int maxHighNotes = maxNotes;
    if (!single && range.$1 != range.$2) {
      final int minStr = min(range.$1, range.$2);
      final int maxStr = max(range.$1, range.$2);
      maxLowNotes = 0;
      for (int s = minStr + 1; s <= maxStr; s++) {
        maxLowNotes = max(maxLowNotes, (box[s] ?? const <int>[]).length);
      }
      maxHighNotes = 0;
      for (int s = minStr; s <= maxStr - 1; s++) {
        maxHighNotes = max(maxHighNotes, (box[s] ?? const <int>[]).length);
      }
    }

    MotifFit? fit;
    if (!single && preset.pathway == "Custom Motif Builder") {
      fit = engine.analyzeMotifClamping(box, preset.motifString, range.$1, range.$2);
    }
    return MotifInfo(
      maxNotes,
      fit,
      maxLowNotes: maxLowNotes,
      maxHighNotes: maxHighNotes,
    );
  }

  /// First and last string of the preset's string range (1..6, 1 = high e).
  (int, int) _stringRange(LickPreset preset) {
    int st = 6;
    int en = 1;
    if (preset.system != StudioSystems.singleString && preset.fragment.contains('-') && !preset.fragment.contains('Strings')) {
      final List<String> parts = preset.fragment.split('-');
      st = (int.tryParse(parts[0].trim()) ?? 6).clamp(1, 6);
      en = (parts.length > 1 ? (int.tryParse(parts[1].trim()) ?? 1) : 1).clamp(1, 6);
    }
    return (st, en);
  }

  /// How well the notes-per-string run of [preset] fits.
  NpsFit? analyzeNpsFit(LickPreset preset) {
    final bool isThree = preset.system == StudioSystems.threeNps;
    if (!isThree && preset.system != StudioSystems.customNps) return null;

    engine.setTuning(preset.tuning);
    final (int, int) range = _stringRange(preset);
    final List<int> targets = [for (int s = min(range.$1, range.$2); s <= max(range.$1, range.$2); s++) s];
    final List<int> profile = isThree ? List<int>.filled(6, 3) : NpsProfile.parse(preset.customNps).counts;

    final Map<int, List<int>> box = engine.getScaleNotesCustomNPS(
        preset.key, preset.scale, preset.startFret, List<int>.of(targets), profile);
    final Map<int, int> requested = {for (final int s in targets) s: profile[s - 1]};
    return engine.analyzeNpsFit(preset.key, preset.scale, requested, box);
  }

  // [atomic:stage1_motif_return_and_max_notes]
  List<List<int>> buildSequenceForPreset(
    LickPreset preset, {
    int selectionStart = -1,
    int selectionEnd = -1,
    int? maxNotes,
  }) {
    engine.setTuning(preset.tuning);
    lastBaseNoteCount = 0;
    lastFlattenedNoteCount = 0;
    lastFullPlayableCount = 0;
    lastActiveBoxFrets = const {};

    if (preset.system == "Manual Entry") {
      List<List<int>> base = parseManualTab(preset.manualTabString);
      base = _applyPatternMultiplier(base, preset);
      List<List<int>> seq = engine.applyIntervalBreaks(base, preset.breakInterval, preset.breakLength);
      if (preset.endRests > 0) {
        if (selectionStart != -1 && selectionEnd != -1 && selectionStart != selectionEnd) {
          int insertIdx = max(selectionStart, selectionEnd) + 1;
          insertIdx = insertIdx.clamp(0, seq.length);
          seq.insertAll(insertIdx, List.generate(preset.endRests, (_) => [-1, -1]));
        } else {
          for (int i = 0; i < preset.endRests; i++) {
            seq.add([-1, -1]);
          }
        }
      }
      return seq;
    }

    final (int, int) range = _stringRange(preset);
    final int stStr = range.$1;
    final int enStr = range.$2;

    List<int> targetStrings = [];
    if (preset.system != "Single String Horizontal") {
      int minStr = min(stStr, enStr);
      int maxStr = max(stStr, enStr);
      targetStrings = [for (int i = minStr; i <= maxStr; i++) i];
    }

    Map<int, List<int>> boxDict;
    if (preset.system == "Single String Horizontal") {
      final int safeTarget = (int.tryParse(preset.fragment) ?? 1).clamp(1, 6);
      boxDict = engine.getScaleNotesSingleString(preset.key, preset.scale, preset.startFret, safeTarget);
      lastActiveBoxFrets = {
        safeTarget: (boxDict[safeTarget] ?? const <int>[]).toSet(),
      };
    } else if (preset.system == "3-Note-Per-String (3NPS)") {
      final List<int> activeStrs = targetStrings.isEmpty ? [1, 2, 3, 4, 5, 6] : targetStrings;
      boxDict = engine.getScaleNotes3NPS(preset.key, preset.scale, preset.startFret, activeStrs);
      lastActiveBoxFrets = {
        for (final int s in activeStrs) s: (boxDict[s] ?? const <int>[]).toSet(),
      };
    } else if (preset.system == "Custom Notes-Per-String") {
      final List<int> npsProfile = NpsProfile.parse(preset.customNps).counts;
      final List<int> activeStrs = targetStrings.isEmpty ? [1, 2, 3, 4, 5, 6] : targetStrings;
      boxDict = engine.getScaleNotesCustomNPS(preset.key, preset.scale, preset.startFret, activeStrs, npsProfile);
      lastActiveBoxFrets = {
        for (final int s in activeStrs) s: (boxDict[s] ?? const <int>[]).toSet(),
      };
    } else {
      final List<int> activeStrs = targetStrings.isEmpty ? [1, 2, 3, 4, 5, 6] : targetStrings;
      boxDict = engine.getScaleNotesBox(preset.key, preset.scale, preset.startFret, activeStrs);
      lastActiveBoxFrets = {
        for (final int s in activeStrs) s: (boxDict[s] ?? const <int>[]).toSet(),
      };
    }

    List<List<int>> currentSequence = [];

    if (preset.system == "Single String Horizontal") {
      final int target = (int.tryParse(preset.fragment) ?? 1).clamp(1, 6);
      final List<List<int>> base = engine.flattenBoxDict(boxDict, target, target);
      lastBaseNoteCount = base.length;
      lastFlattenedNoteCount = base.length;
      final bool descending = preset.direction == "Descend -> Ascend" || preset.direction == "One-Way (Descend)";

      if (preset.pathway == "Custom Motif Builder") {
        currentSequence = engine.buildSingleStringMotif(boxDict, preset.motifString, target, preset.direction);
      } else {
        List<List<int>> patternNotes;
        if (preset.pathway == "Custom Sequence (Indices)") {
          patternNotes = engine.buildCustomSequence(base, preset.motifString.isNotEmpty ? preset.motifString : preset.fragment);
        } else if (preset.pathway == "3-Step Triplet") {
          patternNotes = engine.apply3StepSequence(base);
        } else if (preset.pathway == "4-Step 16th") {
          patternNotes = engine.apply4StepSequence(base);
        } else if (preset.pathway == "Note Skipping") {
          patternNotes = engine.applyNoteSkipping(base);
        } else {
          patternNotes = base;
        }
        final List<List<int>> oriented = descending ? patternNotes.reversed.toList() : patternNotes;
        if (preset.direction.startsWith("One-Way")) {
          currentSequence = oriented;
        } else {
          currentSequence = oriented.isEmpty ? [] : [...oriented, ...oriented.reversed.skip(1)];
        }
      }
    } else {
      final List<List<int>> flattenedBase = engine.flattenBoxDict(boxDict, stStr, enStr);
      lastFlattenedNoteCount = flattenedBase.length;
      List<List<int>> patternNotes;

      if (preset.pathway == "Custom Motif Builder") {
        final String motifStr = preset.motifString
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .join(',');
        patternNotes = engine.buildCustomMotif(boxDict, motifStr, stStr, enStr);

        if (preset.direction.startsWith("One-Way")) {
          currentSequence = patternNotes;
        } else {
          final List<List<int>> returnNotes =
              engine.buildCustomMotif(boxDict, motifStr, enStr, stStr);
          currentSequence = [...patternNotes, ...returnNotes];
        }
      } else {
        List<List<int>> baseNotes = flattenedBase;
        lastBaseNoteCount = baseNotes.length;
        if (preset.pathway == "Custom Sequence (Indices)") {
          String sequenceStr = preset.motifString.isNotEmpty ? preset.motifString : preset.fragment;
          patternNotes = engine.buildCustomSequence(baseNotes, sequenceStr);
        } else {
          if (preset.pathway == "3-Step Triplet") {
            patternNotes = engine.apply3StepSequence(baseNotes);
          } else if (preset.pathway == "4-Step 16th") {
            patternNotes = engine.apply4StepSequence(baseNotes);
          } else if (preset.pathway == "Note Skipping") {
            patternNotes = engine.applyNoteSkipping(baseNotes);
          } else {
            patternNotes = baseNotes;
          }
        }

        if (preset.direction.startsWith("One-Way")) {
          currentSequence = patternNotes;
        } else {
          currentSequence = [...patternNotes, ...patternNotes.reversed.skip(1)];
        }
      }
    }

    if (currentSequence.isNotEmpty) {
      currentSequence = _applyPatternMultiplier(currentSequence, preset);
      lastFullPlayableCount = currentSequence.length;

      if (maxNotes != null && maxNotes > 0 && maxNotes < currentSequence.length) {
        currentSequence = currentSequence.sublist(0, maxNotes);
      }

      currentSequence = engine.applyIntervalBreaks(currentSequence, preset.breakInterval, preset.breakLength);

      if (preset.endRests > 0) {
        if (selectionStart != -1 && selectionEnd != -1 && selectionStart != selectionEnd) {
          int insertIdx = max(selectionStart, selectionEnd) + 1;
          insertIdx = insertIdx.clamp(0, currentSequence.length);
          currentSequence.insertAll(insertIdx, List.generate(preset.endRests, (_) => [-1, -1]));
        } else {
          for (int i = 0; i < preset.endRests; i++) {
            currentSequence.add([-1, -1]);
          }
        }
      }
    }

    return currentSequence;
  }

  static double _beatsOf(String rhythm) =>
      const {"Quarter": 1.0, "8th": 0.5, "16th": 0.25, "32nd": 0.125}[rhythm] ?? 0.25;

  int _notesInBeats(List<String> pattern, double beats) {
    if (pattern.isEmpty || beats <= 0) return 16;
    double acc = 0.0;
    int n = 0;
    while (acc < beats - 1e-6 && n < 512) {
      acc += _beatsOf(pattern[n % pattern.length]);
      n++;
    }
    return max(1, n);
  }

  int calculateNotesPerMeasure(String timeSig, String rhythm, {String? customRhythm, int? autoNotes}) {
    final List<String> pattern = parsePatternString(rhythm, customRhythmOverride: customRhythm);
    final TimeSig? sig = TimeSig.parse(timeSig);
    if (sig != null) return _notesInBeats(pattern, sig.quarterNotes);
    if (autoNotes != null && autoNotes > 0) return autoNotes;
    return _notesInBeats(pattern, 4.0);
  }

  double peakNotesPerSecond(int tempo, List<String> pattern) {
    if (pattern.isEmpty || tempo <= 0) return 0.0;
    double shortest = double.infinity;
    for (final String p in pattern) {
      shortest = min(shortest, _beatsOf(p));
    }
    return shortest <= 0 ? 0.0 : (tempo / 60.0) / shortest;
  }

  double notesPerSecond(int tempo, List<String> pattern) {
    if (pattern.isEmpty || tempo <= 0) return 0.0;
    double beats = 0.0;
    for (final String p in pattern) {
      beats += _beatsOf(p);
    }
    return beats <= 0 ? 0.0 : (tempo / 60.0) * pattern.length / beats;
  }
}
