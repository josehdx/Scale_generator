/// Names of the studio "systems" (how the notes of a scale are laid out).
class StudioSystems {
  /// Was "Box Position / CAGED". That name promised fixed box / CAGED shapes,
  /// but the system takes every scale note inside a 4-fret window.
  static const String fretWindow = 'Fret Window (4 frets)';
  static const String legacyBox = 'Box Position / CAGED';
  static const String threeNps = '3-Note-Per-String (3NPS)';
  static const String customNps = 'Custom Notes-Per-String';
  static const String singleString = 'Single String Horizontal';
  static const String manual = 'Manual Entry';

  /// Old saved presets use the legacy name; they load as the same behaviour.
  static String migrate(String system) => system == legacyBox ? fretWindow : system;

  static bool isNps(String system) => system == threeNps || system == customNps;

  /// One-line explanation shown under the System dropdown.
  static String hint(String system) {
    switch (migrate(system)) {
      case fretWindow:
        return 'Every scale note inside 4 frets, starting at Start Fret. '
            'A free window, not a fixed CAGED shape.';
      case threeNps:
        return '3 notes on every string, rising in pitch from the 6th string up.';
      case customNps:
        return 'Notes per string follow the profile; the run rises in pitch from the 6th string up.';
      case singleString:
        return 'Scale notes along one string, from Start Fret to the end of the neck (fret 24).';
      default:
        return '';
    }
  }
}
