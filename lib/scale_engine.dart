import 'dart:math';

/// How well a notes-per-string run matches what was asked for.
///
/// The run is built upward in pitch from the lowest requested string and stops
/// at fret 24, so a high start fret can leave strings short. A profile with too
/// few notes for the string spacing can also skip scale notes between strings.
class NpsFit {
  /// String number -> notes asked for.
  final Map<int, int> requested;

  /// String number -> notes actually produced.
  final Map<int, int> generated;

  /// One entry per place where scale notes are skipped between two strings:
  /// `[lowerPitchedString, higherPitchedString, skippedScaleNotes]`.
  final List<List<int>> gaps;

  const NpsFit(this.requested, this.generated, this.gaps);

  int get requestedTotal => requested.values.fold(0, (int a, int b) => a + b);
  int get generatedTotal => generated.values.fold(0, (int a, int b) => a + b);
  bool get isShort => generatedTotal < requestedTotal;
  bool get hasGaps => gaps.isNotEmpty;
  int get skippedTotal => gaps.fold(0, (int a, List<int> g) => a + g[2]);

  /// Strings that got fewer notes than requested, lowest number first.
  List<int> get shortStrings => [
        for (final MapEntry<int, int> e in requested.entries)
          if ((generated[e.key] ?? 0) < e.value) e.key
      ]..sort();
}

/// How the motif builder's tokens land on the strings of the current position.
/// A token such as L4 asks for the 4th note of a string; when that string has
/// fewer notes the generator repeats the string's last note.
class MotifFit {
  /// Notes the motif produces over all string pairs.
  final int total;

  /// How many of them repeat a string's last note because the string is short.
  final int clamped;

  /// The tokens that were clamped somewhere, e.g. ["L4", "H4"].
  final List<String> clampedTokens;

  const MotifFit(this.total, this.clamped, this.clampedTokens);
}

class ScaleEngine {
  final Map<String, int> noteMap = {
    'C': 0, 'C#': 1, 'D': 2, 'D#': 3, 'E': 4, 'F': 5,
    'F#': 6, 'G': 7, 'G#': 8, 'A': 9, 'A#': 10, 'B': 11
  };

  final Map<String, List<int>> scaleFormulas = {
    'Minor Pentatonic': [0, 3, 5, 7, 10],
    'Major Pentatonic': [0, 2, 4, 7, 9],
    'Blues Scale': [0, 3, 5, 6, 7, 10],
    'Natural Minor': [0, 2, 3, 5, 7, 8, 10],
    'Major (Ionian)': [0, 2, 4, 5, 7, 9, 11],
    'Harmonic Minor': [0, 2, 3, 5, 7, 8, 11],
    'Melodic Minor': [0, 2, 3, 5, 7, 9, 11],
    'Harmonic Major': [0, 2, 4, 5, 7, 8, 11],
    'Phrygian Dominant': [0, 1, 4, 5, 7, 8, 10],
    'Dorian': [0, 2, 3, 5, 7, 9, 10],
    'Mixolydian': [0, 2, 4, 5, 7, 9, 10]
  };

  Map<int, int> openStrings = {1: 64, 2: 59, 3: 55, 4: 50, 5: 45, 6: 40};

  final Map<String, Map<int, int>> tunings = {
    'Standard E': {1: 64, 2: 59, 3: 55, 4: 50, 5: 45, 6: 40},
    'Drop D': {1: 64, 2: 59, 3: 55, 4: 50, 5: 45, 6: 38},
    'Eb Standard': {1: 63, 2: 58, 3: 54, 4: 49, 5: 44, 6: 39},
    'D Standard': {1: 62, 2: 57, 3: 53, 4: 48, 5: 43, 6: 38},
  };

  /// Switches the open-string pitches used by every generator below.
  /// Returns false (and leaves the tuning unchanged) for an unknown name.
  bool setTuning(String tuningName) {
    final t = tunings[tuningName];
    if (t == null) return false;
    openStrings = t;
    return true;
  }

  Map<int, List<int>> getScaleNotesBox(String key, String scale, int startFret, List<int> targetStrings) {
    int rootPc = noteMap[key] ?? 0;
    List<int> scalePcs = (scaleFormulas[scale] ?? []).map((step) => (rootPc + step) % 12).toList();

    Map<int, List<int>> boxDict = {};
    for (int stringNum in targetStrings) {
      int openMidi = openStrings[stringNum]!;
      List<int> stringFrets = [];
      for (int fret = startFret; fret < startFret + 4; fret++) {
        if (fret <= 24 && scalePcs.contains((openMidi + fret) % 12)) stringFrets.add(fret);
      }
      boxDict[stringNum] = stringFrets;
    }
    return boxDict;
  }

  Map<int, List<int>> getScaleNotes3NPS(String key, String scale, int startFret, List<int> targetStrings) {
    return _buildAscendingNPSBox(key, scale, startFret, targetStrings, List.filled(6, 3));
  }

  Map<int, List<int>> getScaleNotesCustomNPS(String key, String scale, int startFret, List<int> targetStrings, List<int> npsProfile) {
    return _buildAscendingNPSBox(key, scale, startFret, targetStrings, npsProfile);
  }

  Map<int, List<int>> _buildAscendingNPSBox(String key, String scale, int startFret, List<int> targetStrings, List<int> npsProfile) {
    int rootPc = noteMap[key] ?? 0;
    List<int> scalePcs = (scaleFormulas[scale] ?? []).map((step) => (rootPc + step) % 12).toList();
    Map<int, List<int>> boxDict = {};
    int lastMinPitch = -1;

    // Sorted COPY: the old `targetStrings..sort(...)` reordered the caller's list.
    final List<int> orderedStrings = List<int>.of(targetStrings)..sort((a, b) => b.compareTo(a));
    for (int stringNum in orderedStrings) {
      int openMidi = openStrings[stringNum]!;
      List<int> stringFrets = [];
      
      int fret = (lastMinPitch != -1) ? max(0, lastMinPitch + 1 - openMidi) : startFret;
      int targetNotes = npsProfile.length == 6 ? npsProfile[stringNum - 1] : 3;

      while (stringFrets.length < targetNotes && fret <= 24) {
        int pitch = openMidi + fret;
        if (scalePcs.contains(pitch % 12) && pitch > lastMinPitch) {
          stringFrets.add(fret);
          lastMinPitch = pitch;
        }
        fret++;
      }
      boxDict[stringNum] = stringFrets;
    }
    return boxDict;
  }

  /// Compares a generated NPS run with what was requested.
  /// [requested] maps string number -> notes asked for (only the strings used);
  /// [boxDict] is the result of [getScaleNotesCustomNPS] / [getScaleNotes3NPS].
  NpsFit analyzeNpsFit(String key, String scale, Map<int, int> requested, Map<int, List<int>> boxDict) {
    final int rootPc = noteMap[key] ?? 0;
    final Set<int> scalePcs = (scaleFormulas[scale] ?? []).map((step) => (rootPc + step) % 12).toSet();

    final Map<int, int> generated = {
      for (final int s in requested.keys) s: (boxDict[s] ?? const <int>[]).length,
    };

    // Every note as [pitch, string], lowest pitch first.
    final List<List<int>> notes = [];
    for (final int s in requested.keys) {
      final int? open = openStrings[s];
      if (open == null) continue;
      for (final int f in boxDict[s] ?? const <int>[]) {
        notes.add([open + f, s]);
      }
    }
    notes.sort((a, b) => a[0].compareTo(b[0]));

    final List<List<int>> gaps = [];
    for (int i = 1; i < notes.length; i++) {
      int skipped = 0;
      for (int p = notes[i - 1][0] + 1; p < notes[i][0]; p++) {
        if (scalePcs.contains(p % 12)) skipped++;
      }
      if (skipped > 0) gaps.add([notes[i - 1][1], notes[i][1], skipped]);
    }
    return NpsFit(requested, generated, gaps);
  }

  Map<int, List<int>> getScaleNotesSingleString(String key, String scale, int startFret, int targetString) {
    int rootPc = noteMap[key] ?? 0;
    List<int> scalePcs = (scaleFormulas[scale] ?? []).map((step) => (rootPc + step) % 12).toList();
    int openMidi = openStrings[targetString]!;

    List<int> stringFrets = [];
    // The whole rest of the neck, same end as every other system (Box, 3NPS,
    // Custom NPS all search up to fret 24). The old code stopped 15 frets after
    // startFret, so starting at fret 0 showed only one octave-and-change instead
    // of the full scale: on C Minor Pentatonic from fret 0 it stopped at fret 15
    // and silently dropped the notes at frets 18, 20 and 23.
    for (int fret = startFret; fret <= 24; fret++) {
      if (scalePcs.contains((openMidi + fret) % 12)) stringFrets.add(fret);
    }
    return {targetString: stringFrets};
  }

  List<List<int>> flattenBoxDict(Map<int, List<int>> boxDict, int startStr, int endStr) {
    List<List<int>> flatNotes = [];
    if (startStr >= endStr) { 
      int lastPitch = -1;
      for (int s = startStr; s >= endStr; s--) {
        List<int> frets = (boxDict[s] ?? []).toList()..sort();
        for (int f in frets) {
          int pitch = openStrings[s]! + f;
          if (pitch > lastPitch) {
            flatNotes.add([s, f]);
            lastPitch = pitch;
          }
        }
      }
    } else { 
      int lastPitch = 999;
      for (int s = startStr; s <= endStr; s++) {
        List<int> frets = (boxDict[s] ?? []).toList()..sort((a, b) => b.compareTo(a));
        for (int f in frets) {
          int pitch = openStrings[s]! + f;
          if (pitch < lastPitch) {
            flatNotes.add([s, f]);
            lastPitch = pitch;
          }
        }
      }
    }
    return flatNotes;
  }

  List<List<int>> apply3StepSequence(List<List<int>> baseNotes) {
    List<List<int>> result = [];
    for (int i = 0; i < baseNotes.length - 2; i++) {
      result.addAll([baseNotes[i], baseNotes[i + 1], baseNotes[i + 2]]);
    }
    return result;
  }

  List<List<int>> apply4StepSequence(List<List<int>> baseNotes) {
    List<List<int>> result = [];
    for (int i = 0; i < baseNotes.length - 3; i++) {
      result.addAll([baseNotes[i], baseNotes[i + 1], baseNotes[i + 2], baseNotes[i + 3]]);
    }
    return result;
  }

  List<List<int>> applyNoteSkipping(List<List<int>> baseNotes) {
    List<List<int>> result = [];
    for (int i = 0; i < baseNotes.length - 2; i++) {
      result.addAll([baseNotes[i], baseNotes[i + 2]]);
    }
    return result;
  }

  List<List<int>> buildCustomSequence(List<List<int>> baseNotes, String sequenceStr) {
    List<List<int>> result = [];
    if (baseNotes.isEmpty) return result;
    
    List<String> tokens = sequenceStr.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    for (String token in tokens) {
      int? idx = int.tryParse(token);
      if (idx != null && idx > 0 && idx <= baseNotes.length) result.add(baseNotes[idx - 1]);
    }
    return result;
  }

  List<List<int>> buildSingleStringMotif(Map<int, List<int>> boxDict, String rawMotif, int targetString, String direction) {
    List<int> frets = boxDict[targetString] ?? [];
    if (frets.isEmpty) return [];

    frets.sort();

    List<int> tokens = [];
    List<String> parts = rawMotif.split(',').where((p) => p.trim().isNotEmpty).toList();
    for (String p in parts) {
      String clean = p.replaceAll(RegExp(r'[A-Za-z]'), '');
      int? idx = int.tryParse(clean);
      if (idx != null && idx > 0) tokens.add(idx - 1);
    }

    if (tokens.isEmpty) return [];

    int windowSize = tokens.reduce(max) + 1;
    List<List<int>> ascendSeq = [];
    List<List<int>> descendSeq = [];

    for (int windowStart = 0; windowStart <= frets.length - windowSize; windowStart++) {
      for (int t in tokens) {
        ascendSeq.add([targetString, frets[windowStart + t]]);
      }
    }

    for (int windowStart = frets.length - windowSize; windowStart >= 0; windowStart--) {
      for (int t in tokens) {
        descendSeq.add([targetString, frets[windowStart + t]]);
      }
    }

    if (direction.startsWith("One-Way (Ascend)")) return ascendSeq;
    if (direction.startsWith("One-Way (Descend)")) return descendSeq;
    if (direction == "Ascend -> Descend") {
      if (ascendSeq.isEmpty) return descendSeq;
      return [...ascendSeq, ...descendSeq.skip(tokens.length)];
    }
    if (direction == "Descend -> Ascend") {
      if (descendSeq.isEmpty) return ascendSeq;
      return [...descendSeq, ...ascendSeq.skip(tokens.length)];
    }
    
    return ascendSeq;
  }

  /// Counts the motif notes that [buildCustomMotif] would clamp to a string's
  /// last note (same pairs, same tokens, same rules).
  MotifFit analyzeMotifClamping(Map<int, List<int>> boxDict, String rawMotif, int startStr, int endStr) {
    if (startStr == endStr) return const MotifFit(0, 0, []);
    final List<List<int>> pairs = [];
    if (startStr > endStr) {
      for (int i = startStr; i > endStr; i--) {
        pairs.add([i, i - 1]);
      }
    } else {
      for (int i = startStr; i < endStr; i++) {
        pairs.add([i + 1, i]);
      }
    }
    final List<List<Object>> tokens = []; // [side, index]
    for (String p in rawMotif.split(',').where((p) => p.trim().isNotEmpty)) {
      p = p.trim().toUpperCase();
      if (p.length < 2) continue;
      final String side = p[0];
      final int? idx = int.tryParse(p.substring(1));
      if (idx != null && idx > 0 && (side == 'L' || side == 'H')) tokens.add([side, idx - 1]);
    }
    int total = 0;
    int clamped = 0;
    final List<String> names = [];
    for (final List<int> pair in pairs) {
      for (final List<Object> t in tokens) {
        final int targetStr = (t[0] == 'L') ? pair[0] : pair[1];
        final List<int>? frets = boxDict[targetStr];
        if (frets == null || frets.isEmpty) continue;
        total++;
        if ((t[1] as int) >= frets.length) {
          clamped++;
          final String name = '${t[0]}${(t[1] as int) + 1}';
          if (!names.contains(name)) names.add(name);
        }
      }
    }
    return MotifFit(total, clamped, names);
  }

  List<List<int>> buildCustomMotif(Map<int, List<int>> boxDict, String rawMotif, int startStr, int endStr) {
    if (startStr == endStr) return [];
    
    List<List<int>> pairs = [];
    if (startStr > endStr) { 
      for (int i = startStr; i > endStr; i--) {
        pairs.add([i, i - 1]);
      }
    } else { 
      for (int i = startStr; i < endStr; i++) {
        pairs.add([i + 1, i]);
      }
    }

    List<Map<String, dynamic>> tokens = [];
    List<String> parts = rawMotif.split(',').where((p) => p.trim().isNotEmpty).toList();
    for (String p in parts) {
      p = p.trim().toUpperCase();
      if (p.length < 2) continue;
      String side = p[0];
      int? idx = int.tryParse(p.substring(1));
      if (idx != null && idx > 0 && (side == 'L' || side == 'H')) tokens.add({'side': side, 'idx': idx - 1});
    }

    List<List<int>> sequence = [];
    for (var pair in pairs) {
      int lowStr = pair[0]; 
      int highStr = pair[1]; 
      
      for (var t in tokens) {
        int targetStr = (t['side'] == 'L') ? lowStr : highStr;
        List<int>? frets = boxDict[targetStr];
        if (frets != null && frets.isNotEmpty) {
          int safeIdx = t['idx'].clamp(0, frets.length - 1);
          sequence.add([targetStr, frets[safeIdx]]);
        }
      }
    }
    return sequence;
  }

  List<List<int>> applyIntervalBreaks(List<List<int>> sequence, int interval, int breakLen) {
    if (interval <= 0 || breakLen <= 0 || sequence.isEmpty) return sequence;
    List<List<int>> result = [];
    for (int i = 0; i < sequence.length; i++) {
      result.add(sequence[i]);
      if ((i + 1) % interval == 0) {
        for (int b = 0; b < breakLen; b++) {
          result.add([-1, -1]);
        }
      }
    }
    return result;
  }

  String renderAsciiTab(
    List<List<int>> noteSequence, {
    required int notesPerMeasure,
    required String rhythmLabel,
    required String nps,
    int measuresPerSystem = 1,
    int beatsPerMeasure = 4,
    int tempo = 120,
    String? timeSignatureLabel,
  }) {
    int notesPerSystem = notesPerMeasure * (measuresPerSystem <= 0 ? 999 : measuresPerSystem);
    Map<int, String> stringLabels = {1: 'e', 2: 'B', 3: 'G', 4: 'D', 5: 'A', 6: 'E'};
    
    List<String> outputLines = [
      "Tempo: $tempo BPM ($nps Notes/Sec)", 
      "Time Signature: ${timeSignatureLabel ?? '$beatsPerMeasure/4'}", 
      "Rhythm: $rhythmLabel", 
      ""
    ];

    for (int sysStart = 0; sysStart < noteSequence.length; sysStart += notesPerSystem) {
      int sysEnd = min(sysStart + notesPerSystem, noteSequence.length);
      List<List<int>> systemNotes = noteSequence.sublist(sysStart, sysEnd);
      
      Map<int, String> systemGrid = {for (int s = 1; s <= 6; s++) s: "${stringLabels[s]}|"};
      
      for (int idx = 0; idx < systemNotes.length; idx++) {
        var note = systemNotes[idx];
        if (idx > 0 && idx % notesPerMeasure == 0) {
          for (int s = 1; s <= 6; s++) {
            systemGrid[s] = "${systemGrid[s]}|";
          }
        }
        int colWidth = (note[0] != -1 && note[1] >= 10) ? 4 : 3;
        for (int s = 1; s <= 6; s++) {
          if (s == note[0]) {
            systemGrid[s] = "${systemGrid[s]}-${note[1]}-";
          } else {
            systemGrid[s] = systemGrid[s]! + ("-" * colWidth);
          }
        }
      }
      
      for (int s = 1; s <= 6; s++) {
        systemGrid[s] = "${systemGrid[s]}|";
        outputLines.add(systemGrid[s]!);
      }
      outputLines.add("");
    }
    return outputLines.join("\n");
  }
}