/// The "notes per string" profile typed in the studio (Custom Notes-Per-String).
///
/// ORDER: the FIRST number is string 1 (the high e) and the LAST number is
/// string 6 (the low E) - exactly like the field label "e, B, G, D, A, E".
/// The run itself is played from the 6th string upward.
///
/// Parsing is strict about *what is wrong* (the old parser silently turned any
/// problem into "3 notes on every string") but forgiving about separators and
/// a trailing comma.
class NpsProfile {
  static const int stringCount = 6;

  /// More than this on one string is almost certainly a typo.
  static const int maxPerString = 8;

  static const List<int> defaultCounts = [3, 3, 3, 3, 3, 3];

  /// Names of strings 1..6.
  static const List<String> stringNames = ['e', 'B', 'G', 'D', 'A', 'E'];

  /// Notes per string; index 0 = string 1 (high e), index 5 = string 6 (low E).
  /// Always 6 entries: [defaultCounts] when the text is not valid.
  final List<int> counts;

  /// Why the text is not valid, or null when it is.
  final String? error;

  const NpsProfile._(this.counts, this.error);

  bool get isValid => error == null;

  int get total => counts.fold(0, (int a, int b) => a + b);

  /// "3,3,4,3,4,3" - the form that is stored in presets.
  String get canonical => counts.join(',');

  /// "e 3 | B 3 | G 4 | D 3 | A 4 | E 3"
  String get summary =>
      [for (int i = 0; i < stringCount; i++) '${stringNames[i]} ${counts[i]}'].join(' | ');

  /// Notes asked for on string [stringNum] (1..6).
  int forString(int stringNum) => counts[(stringNum - 1).clamp(0, stringCount - 1)];

  static NpsProfile parse(String text) {
    final List<String> parts =
        text.split(RegExp(r'[,;\s]+')).where((String s) => s.isNotEmpty).toList();
    if (parts.isEmpty) {
      return const NpsProfile._(defaultCounts, 'Enter 6 numbers, one per string (e, B, G, D, A, E).');
    }
    final List<int> values = [];
    for (final String p in parts) {
      final int? v = int.tryParse(p);
      if (v == null) {
        return NpsProfile._(defaultCounts, '"$p" is not a whole number.');
      }
      if (v < 0 || v > maxPerString) {
        return NpsProfile._(defaultCounts, 'Each value must be 0 to $maxPerString (found $v).');
      }
      values.add(v);
    }
    if (values.length != stringCount) {
      return NpsProfile._(defaultCounts,
          'Need $stringCount numbers, one per string (e, B, G, D, A, E); found ${values.length}.');
    }
    if (values.every((int v) => v == 0)) {
      return const NpsProfile._(defaultCounts, 'At least one string needs a note.');
    }
    return NpsProfile._(List<int>.unmodifiable(values), null);
  }
}
