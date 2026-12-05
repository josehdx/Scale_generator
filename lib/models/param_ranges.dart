/// One place for the allowed range of every numeric studio parameter.
///
/// Before this table the same limits were written separately in the widgets,
/// the screen's change handlers and the preset sanitizer, and they disagreed
/// (the start-fret slider stopped at 20 while the clamp and sanitizer allowed 24).
class ParamRange {
  final int min;
  final int max;
  const ParamRange(this.min, this.max);

  int clamp(int value) => value < min ? min : (value > max ? max : value);
  bool contains(int value) => value >= min && value <= max;
}

class ParamRanges {
  static const ParamRange tempo = ParamRange(40, 300);

  /// The engine stops at fret 24.
  static const ParamRange startFret = ParamRange(0, 24);

  /// 0 = the whole tab on one line.
  static const ParamRange measuresPerLine = ParamRange(0, 16);

  /// "X Pattern": how many times each lick is repeated.
  static const ParamRange patternMultiplier = ParamRange(1, 32);

  /// 0 = no pause.
  static const ParamRange breakInterval = ParamRange(0, 64);
  static const ParamRange breakLength = ParamRange(0, 32);

  /// Silent notes added at the end ("Loop gap").
  static const ParamRange endRests = ParamRange(0, 64);

  /// MIDI velocity of an accent.
  static const ParamRange accent = ParamRange(0, 127);
}
