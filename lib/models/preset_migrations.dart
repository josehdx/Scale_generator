import 'studio_systems.dart';

/// Upgrades saved presets (and the autosaved session) to the current format.
///
/// Every preset is written with a `schemaVersion`. A preset without one was
/// saved before versioning existed and counts as version 1. Each format change
/// gets ONE step here, so loading never depends on scattered special cases and
/// an old file always opens with the notes it had before.
///
/// History
///  * 1 -> 2: the system "Box Position / CAGED" became "Fret Window (4 frets)"
///            and the old rhythm name "16th" became "Straight 16ths".
///
/// What is NOT a migration: values that are merely out of range or inconsistent
/// (accent length, direction text, NPS text). Those are healed by
/// `PresetSanitizer` when a preset is loaded, because they can also be wrong in
/// a preset that has the newest version.
class PresetMigrations {
  static const int currentVersion = 2;
  static const String versionKey = 'schemaVersion';

  /// The version a JSON map was written with (1 when it has none).
  static int versionOf(Map<String, dynamic> json) {
    final Object? v = json[versionKey];
    if (v is int && v >= 1) return v;
    if (v is num && v >= 1) return v.toInt();
    return 1;
  }

  /// A copy of [json] upgraded to [currentVersion]. A preset written by a NEWER
  /// app is returned unchanged (no downgrade: unknown fields are kept).
  static Map<String, dynamic> migrate(Map<String, dynamic> json) {
    final Map<String, dynamic> out = Map<String, dynamic>.from(json);
    final int version = versionOf(out);
    if (version > currentVersion) return out;

    if (version < 2) _v1ToV2(out);

    out[versionKey] = currentVersion;
    return out;
  }

  static void _v1ToV2(Map<String, dynamic> j) {
    final Object? system = j['system'];
    if (system is String) j['system'] = StudioSystems.migrate(system);
    if (j['rhythm'] == '16th') j['rhythm'] = 'Straight 16ths';
  }
}
