/// How "Loop Direction" and the Start / End string pickers relate.
///
/// The STRINGS decide which way the run sweeps: start string number greater
/// than end string number means it begins on the low-pitched string and rises
/// (6 to 1 = ascending). The direction text must say the same thing. Before,
/// both could be changed independently, so "Start 1 / End 6" with
/// "One-Way (Ascend)" produced a descending run under an "Ascend" label.
class DirectionRules {
  static const String oneWayAscend = 'One-Way (Ascend)';
  static const String oneWayDescend = 'One-Way (Descend)';
  static const String ascendDescend = 'Ascend -> Descend';
  static const String descendAscend = 'Descend -> Ascend';

  /// True when the direction starts by rising, false when it starts by falling.
  /// Null for an unknown text.
  static bool? startsAscending(String direction) {
    switch (direction) {
      case oneWayAscend:
      case ascendDescend:
        return true;
      case oneWayDescend:
      case descendAscend:
        return false;
      default:
        return null;
    }
  }

  /// True when moving from [start] to [end] rises in pitch (6 to 1). Null when
  /// both are the same string (no sweep).
  static bool? stringsAscend(int start, int end) {
    if (start == end) return null;
    return start > end;
  }

  /// The same direction with the opposite sweep: One-Way (Ascend) <-> One-Way
  /// (Descend), Ascend -> Descend <-> Descend -> Ascend.
  static String flip(String direction) {
    switch (direction) {
      case oneWayAscend:
        return oneWayDescend;
      case oneWayDescend:
        return oneWayAscend;
      case ascendDescend:
        return descendAscend;
      case descendAscend:
        return ascendDescend;
      default:
        return direction;
    }
  }

  /// [direction] adjusted so that it agrees with the string order. Unchanged
  /// when the strings are equal or the text is unknown.
  static String matching(String direction, int start, int end) {
    final bool? stringsUp = stringsAscend(start, end);
    final bool? textUp = startsAscending(direction);
    if (stringsUp == null || textUp == null || stringsUp == textUp) return direction;
    return flip(direction);
  }
}
