/// The length of a "lick": the group of notes that the accent pattern spans
/// and that "X Pattern" repeats.
///
/// * Custom Motif Builder: one note per motif token (10 tokens = 10 notes).
/// * Custom Sequence (Indices): one note per index typed.
/// * 3-Step Triplet: 3.
/// * Anything else (straight runs, 4-step, note skipping, manual entry): 4,
///   one beat of 16th notes.
///
/// The time signature does NOT change this. It used to: the numerator (7 for
/// 7/4) was used as a number of notes, so a 10-note motif at 7/4 got a 7-value
/// accent pattern and X Pattern repeated groups of 7 notes.
class LickLength {
  static const int defaultNotes = 4;

  static int countTokens(String csv) => csv.split(',').where((String e) => e.trim().isNotEmpty).length;

  /// [motifTokens] is the number of motif tokens, [indexCount] the number of
  /// indices typed in the sequence field.
  static int of({
    required String system,
    required String pathway,
    required int motifTokens,
    required int indexCount,
  }) {
    if (system == 'Manual Entry') return defaultNotes;
    switch (pathway) {
      case '3-Step Triplet':
        return 3;
      case 'Custom Motif Builder':
        return motifTokens > 0 ? motifTokens : defaultNotes;
      case 'Custom Sequence (Indices)':
        return indexCount > 0 ? indexCount : defaultNotes;
      default:
        return defaultNotes;
    }
  }

  /// "1,0,0,0": accent on the first note of the lick only.
  static String autoAccent(int length) =>
      List<String>.generate(length < 1 ? 1 : length, (int i) => i == 0 ? '1' : '0').join(',');

  /// True for text that is exactly the automatic pattern of some length.
  static bool isAutoAccent(String text) {
    final List<String> t = text.split(',').map((String e) => e.trim()).where((String e) => e.isNotEmpty).toList();
    return t.isEmpty || (t.first == '1' && t.skip(1).every((String e) => e == '0'));
  }

  /// Pads with 0 or cuts so the pattern has exactly [length] values.
  static String resizeAccent(String text, int length) {
    final List<String> t = text.split(',').map((String e) => e.trim()).where((String e) => e.isNotEmpty).toList();
    final int n = length < 1 ? 1 : length;
    while (t.length < n) {
      t.add('0');
    }
    return t.sublist(0, n).join(',');
  }
}
