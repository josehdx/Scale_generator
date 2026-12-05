/// Feedback for the free-text parameter fields.
///
/// These fields are never blocked: the generator uses what it can and skips
/// the rest. Each function returns a short message that says what will be
/// skipped or changed, or null when everything is used as typed.
class FieldValidators {
  /// Rhythm tokens the generator understands: 4 quarter, 8 eighth, 16 sixteenth,
  /// 32 thirty-second. Everything else is treated as a 16th note.
  static const Set<int> supportedRhythmTokens = {4, 8, 16, 32};

  static List<String> _tokens(String text) =>
      text.split(',').map((String s) => s.trim()).where((String s) => s.isNotEmpty).toList();

  /// Custom rhythm, e.g. "16,16,8".
  static String? rhythm(String text) {
    final List<String> unsupported = [];
    for (final String t in _tokens(text)) {
      final int? v = int.tryParse(t);
      if (v == null || !supportedRhythmTokens.contains(v)) {
        if (!unsupported.contains(t)) unsupported.add(t);
      }
    }
    if (unsupported.isEmpty) return null;
    return unsupported.length == 1
        ? 'Use 4, 8, 16 or 32; ${unsupported.first} plays as a 16th.'
        : 'Use 4, 8, 16 or 32; ${unsupported.join(', ')} play as 16ths.';
  }

  /// Accent pattern, e.g. "1,0,0,0" (1 = max velocity, 0 = normal, or 2-127).
  static String? accent(String text) {
    final List<int> tooBig = [];
    for (final String t in _tokens(text)) {
      final int? v = int.tryParse(t);
      if (v != null && v > 127 && !tooBig.contains(v)) tooBig.add(v);
    }
    if (tooBig.isEmpty) return null;
    return 'Accent values go from 0 to 127; ${tooBig.join(', ')} is capped at 127.';
  }

  /// Note sequence (1-based indices into the notes of the run).
  /// [noteCount] is how many notes the run has; indices outside 1..noteCount
  /// are skipped by the generator.
  static String? indices(String text, int noteCount) {
    final List<String> skipped = [];
    bool hasZero = false;
    for (final String t in _tokens(text)) {
      final int? v = int.tryParse(t);
      if (v == null) continue;
      if (v == 0) {
        hasZero = true;
      } else if (v > noteCount && !skipped.contains(t)) {
        skipped.add(t);
      }
    }
    final List<String> parts = [];
    if (hasZero) parts.add('Indices start at 1; 0 is skipped.');
    if (skipped.isNotEmpty) {
      parts.add(noteCount <= 0
          ? 'There are no notes to pick from yet.'
          : 'Only $noteCount notes exist; ${skipped.join(', ')} ${skipped.length == 1 ? 'is' : 'are'} skipped.');
    }
    return parts.isEmpty ? null : parts.join(' ');
  }
}
