/// A time signature such as 7/4 or 6/8.
///
/// The studio used to read only the numerator and treat it as a number of
/// quarter notes, so 6/8 could not exist and 6/4 and 6/8 would have been the
/// same. The length of a bar in quarter notes is numerator * 4 / denominator.
class TimeSig {
  final int numerator;
  final int denominator;
  const TimeSig(this.numerator, this.denominator);

  /// Denominators the studio accepts.
  static const Set<int> denominators = {2, 4, 8, 16};

  /// Length of one bar in quarter notes (7/4 = 7.0, 6/8 = 3.0, 7/8 = 3.5).
  double get quarterNotes => numerator * 4.0 / denominator;

  String get label => '$numerator/$denominator';

  /// "6/8" -> TimeSig(6, 8). Null for "Auto" or anything that is not valid.
  static TimeSig? parse(String text) {
    final List<String> parts = text.split('/');
    if (parts.length != 2) return null;
    final int? n = int.tryParse(parts[0].trim());
    final int? d = int.tryParse(parts[1].trim());
    if (n == null || d == null || n <= 0 || !denominators.contains(d)) return null;
    return TimeSig(n, d);
  }
}
