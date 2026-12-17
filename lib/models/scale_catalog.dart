// [atomic:ui_honesty_stage1_of_4]
// [atomic:policy_exclusions_stage2]
// [atomic:extra_scales_and_greyout_rules]
// [atomic:stage2_scale_catalog]
/// Metadata for a single musical scale or arpeggio used by [ScaleEngine] and
/// the grouped scale picker UI.
class ScaleDefinition {
  /// Canonical key persisted in saved presets and used in [ScaleEngine.scaleFormulas].
  final String name;

  /// Display category header (e.g. "Pentatonic & Blues", "Major Modes").
  final String category;

  /// Semitone offsets from the root (0..11), strictly ascending.
  final List<int> intervals;

  /// Scale degree formula shown as a hint in the grouped picker.
  final String degrees;

  /// Optional alias or musical character description (also searchable).
  final String? subtitle;

  const ScaleDefinition({
    required this.name,
    required this.category,
    required this.intervals,
    required this.degrees,
    this.subtitle,
  });
}

/// Named group of scales for categorized menus and pickers.
class ScaleCategory {
  final String id;
  final String name;
  final List<ScaleDefinition> scales;

  const ScaleCategory({
    required this.id,
    required this.name,
    required this.scales,
  });
}

/// Single source of truth for all Studio scales/arpeggios and their UI grouping.
///
/// All legacy and previously released scale names are preserved verbatim so
/// existing saved presets and golden snapshots stay 100% compatible.
class ScaleCatalog {
  ScaleCatalog._();

  static const String pentatonicAndBlues = 'Pentatonic & Blues';
  static const String majorModes = 'Major Modes';
  static const String minorAndHarmonic = 'Minor & Harmonic';
  static const String bebopAndJazz = 'Bebop & Jazz';
  static const String symmetricAndExotic = 'Symmetric & Exotic';
  static const String seventhArpeggios = '7th Arpeggios';

  static const List<ScaleCategory> categories = [
    ScaleCategory(
      id: 'pentatonic_blues',
      name: pentatonicAndBlues,
      scales: [
        ScaleDefinition(
          name: 'Minor Pentatonic',
          category: pentatonicAndBlues,
          intervals: [0, 3, 5, 7, 10],
          degrees: '1  b3  4  5  b7',
        ),
        ScaleDefinition(
          name: 'Major Pentatonic',
          category: pentatonicAndBlues,
          intervals: [0, 2, 4, 7, 9],
          degrees: '1  2  3  5  6',
        ),
        ScaleDefinition(
          name: 'Blues Scale',
          category: pentatonicAndBlues,
          intervals: [0, 3, 5, 6, 7, 10],
          degrees: '1  b3  4  b5  5  b7',
          subtitle: 'Minor Blues',
        ),
        ScaleDefinition(
          name: 'Major Blues',
          category: pentatonicAndBlues,
          intervals: [0, 2, 3, 4, 7, 9],
          degrees: '1  2  b3  3  5  6',
        ),
        ScaleDefinition(
          name: 'Dominant Pentatonic',
          category: pentatonicAndBlues,
          intervals: [0, 2, 4, 7, 10],
          degrees: '1  2  3  5  b7',
          subtitle: 'Mixolydian Pentatonic',
        ),
        ScaleDefinition(
          name: 'Minor 6 Pentatonic',
          category: pentatonicAndBlues,
          intervals: [0, 3, 5, 7, 9],
          degrees: '1  b3  4  5  6',
          subtitle: 'Jazz Minor Pentatonic',
        ),
        ScaleDefinition(
          name: 'Hirajoshi',
          category: pentatonicAndBlues,
          intervals: [0, 2, 3, 7, 8],
          degrees: '1  2  b3  5  b6',
          subtitle: 'Japanese minor pentatonic',
        ),
        ScaleDefinition(
          name: 'In Sen',
          category: pentatonicAndBlues,
          intervals: [0, 1, 5, 7, 10],
          degrees: '1  b2  4  5  b7',
          subtitle: 'Japanese Phrygian pentatonic',
        ),
        ScaleDefinition(
          name: 'Kumoi',
          category: pentatonicAndBlues,
          intervals: [0, 2, 3, 7, 9],
          degrees: '1  2  b3  5  6',
          subtitle: 'Japanese Kumoi pentatonic',
        ),
        ScaleDefinition(
          name: 'Iwato',
          category: pentatonicAndBlues,
          intervals: [0, 1, 5, 6, 10],
          degrees: '1  b2  4  b5  b7',
          subtitle: 'Japanese Locrian pentatonic',
        ),
      ],
    ),
    ScaleCategory(
      id: 'major_modes',
      name: majorModes,
      scales: [
        ScaleDefinition(
          name: 'Major (Ionian)',
          category: majorModes,
          intervals: [0, 2, 4, 5, 7, 9, 11],
          degrees: '1  2  3  4  5  6  7',
          subtitle: 'Mode I',
        ),
        ScaleDefinition(
          name: 'Dorian',
          category: majorModes,
          intervals: [0, 2, 3, 5, 7, 9, 10],
          degrees: '1  2  b3  4  5  6  b7',
          subtitle: 'Mode II',
        ),
        ScaleDefinition(
          name: 'Phrygian',
          category: majorModes,
          intervals: [0, 1, 3, 5, 7, 8, 10],
          degrees: '1  b2  b3  4  5  b6  b7',
          subtitle: 'Mode III',
        ),
        ScaleDefinition(
          name: 'Lydian',
          category: majorModes,
          intervals: [0, 2, 4, 6, 7, 9, 11],
          degrees: '1  2  3  #4  5  6  7',
          subtitle: 'Mode IV',
        ),
        ScaleDefinition(
          name: 'Mixolydian',
          category: majorModes,
          intervals: [0, 2, 4, 5, 7, 9, 10],
          degrees: '1  2  3  4  5  6  b7',
          subtitle: 'Mode V',
        ),
        ScaleDefinition(
          name: 'Natural Minor',
          category: majorModes,
          intervals: [0, 2, 3, 5, 7, 8, 10],
          degrees: '1  2  b3  4  5  b6  b7',
          subtitle: 'Aeolian (Mode VI)',
        ),
        ScaleDefinition(
          name: 'Locrian',
          category: majorModes,
          intervals: [0, 1, 3, 5, 6, 8, 10],
          degrees: '1  b2  b3  4  b5  b6  b7',
          subtitle: 'Mode VII',
        ),
      ],
    ),
    ScaleCategory(
      id: 'minor_harmonic',
      name: minorAndHarmonic,
      scales: [
        ScaleDefinition(
          name: 'Harmonic Minor',
          category: minorAndHarmonic,
          intervals: [0, 2, 3, 5, 7, 8, 11],
          degrees: '1  2  b3  4  5  b6  7',
        ),
        ScaleDefinition(
          name: 'Melodic Minor',
          category: minorAndHarmonic,
          intervals: [0, 2, 3, 5, 7, 9, 11],
          degrees: '1  2  b3  4  5  6  7',
          subtitle: 'Jazz Minor',
        ),
        ScaleDefinition(
          name: 'Harmonic Major',
          category: minorAndHarmonic,
          intervals: [0, 2, 4, 5, 7, 8, 11],
          degrees: '1  2  3  4  5  b6  7',
        ),
        ScaleDefinition(
          name: 'Phrygian Dominant',
          category: minorAndHarmonic,
          intervals: [0, 1, 4, 5, 7, 8, 10],
          degrees: '1  b2  3  4  5  b6  b7',
          subtitle: '5th mode of Harmonic Minor',
        ),
        ScaleDefinition(
          name: 'Lydian Dominant',
          category: minorAndHarmonic,
          intervals: [0, 2, 4, 6, 7, 9, 10],
          degrees: '1  2  3  #4  5  6  b7',
          subtitle: '4th mode of Melodic Minor',
        ),
        ScaleDefinition(
          name: 'Altered (Super Locrian)',
          category: minorAndHarmonic,
          intervals: [0, 1, 3, 4, 6, 8, 10],
          degrees: '1  b2  #2  3  b5  #5  b7',
          subtitle: '7th mode of Melodic Minor',
        ),
        ScaleDefinition(
          name: 'Dorian b2',
          category: minorAndHarmonic,
          intervals: [0, 1, 3, 5, 7, 9, 10],
          degrees: '1  b2  b3  4  5  6  b7',
          subtitle: 'Phrygian #6 (2nd mode of Melodic Minor)',
        ),
        ScaleDefinition(
          name: 'Lydian Augmented',
          category: minorAndHarmonic,
          intervals: [0, 2, 4, 6, 8, 9, 11],
          degrees: '1  2  3  #4  #5  6  7',
          subtitle: '3rd mode of Melodic Minor',
        ),
        ScaleDefinition(
          name: 'Locrian #2',
          category: minorAndHarmonic,
          intervals: [0, 2, 3, 5, 6, 8, 10],
          degrees: '1  2  b3  4  b5  b6  b7',
          subtitle: 'Half-Diminished (6th mode of Melodic Minor)',
        ),
        ScaleDefinition(
          name: 'Ukrainian Dorian',
          category: minorAndHarmonic,
          intervals: [0, 2, 3, 6, 7, 9, 10],
          degrees: '1  2  b3  #4  5  6  b7',
          subtitle: 'Dorian #4 (4th mode of Harmonic Minor)',
        ),
        ScaleDefinition(
          name: 'Hungarian Minor',
          category: minorAndHarmonic,
          intervals: [0, 2, 3, 6, 7, 8, 11],
          degrees: '1  2  b3  #4  5  b6  7',
          subtitle: 'Double Harmonic Minor',
        ),
        ScaleDefinition(
          name: 'Double Harmonic Major',
          category: minorAndHarmonic,
          intervals: [0, 1, 4, 5, 7, 8, 11],
          degrees: '1  b2  3  4  5  b6  7',
          subtitle: 'Byzantine / Arabic',
        ),
      ],
    ),
    ScaleCategory(
      id: 'bebop_jazz',
      name: bebopAndJazz,
      scales: [
        ScaleDefinition(
          name: 'Bebop Dominant',
          category: bebopAndJazz,
          intervals: [0, 2, 4, 5, 7, 9, 10, 11],
          degrees: '1  2  3  4  5  6  b7  7',
          subtitle: '8-note Mixolydian + Major 7',
        ),
        ScaleDefinition(
          name: 'Bebop Major',
          category: bebopAndJazz,
          intervals: [0, 2, 4, 5, 7, 8, 9, 11],
          degrees: '1  2  3  4  5  #5  6  7',
          subtitle: '8-note Ionian + #5',
        ),
        ScaleDefinition(
          name: 'Bebop Dorian',
          category: bebopAndJazz,
          intervals: [0, 2, 3, 4, 5, 7, 9, 10],
          degrees: '1  2  b3  3  4  5  6  b7',
          subtitle: '8-note Dorian + Major 3',
        ),
        ScaleDefinition(
          name: 'Bebop Melodic Minor',
          category: bebopAndJazz,
          intervals: [0, 2, 3, 5, 7, 8, 9, 11],
          degrees: '1  2  b3  4  5  b6  6  7',
          subtitle: '8-note Melodic Minor + b6',
        ),
      ],
    ),
    ScaleCategory(
      id: 'symmetric_exotic',
      name: symmetricAndExotic,
      scales: [
        ScaleDefinition(
          name: 'Whole Tone',
          category: symmetricAndExotic,
          intervals: [0, 2, 4, 6, 8, 10],
          degrees: '1  2  3  #4  #5  b7',
          subtitle: '6-note symmetric',
        ),
        ScaleDefinition(
          name: 'Half-Whole Diminished',
          category: symmetricAndExotic,
          intervals: [0, 1, 3, 4, 6, 7, 9, 10],
          degrees: '1  b2  #2  3  #4  5  6  b7',
          subtitle: 'Dominant Diminished',
        ),
        ScaleDefinition(
          name: 'Whole-Half Diminished',
          category: symmetricAndExotic,
          intervals: [0, 2, 3, 5, 6, 8, 9, 11],
          degrees: '1  2  b3  4  b5  b6  6  7',
          subtitle: 'Symmetric Diminished',
        ),
        ScaleDefinition(
          name: 'Augmented',
          category: symmetricAndExotic,
          intervals: [0, 3, 4, 7, 8, 11],
          degrees: '1  b3  3  5  #5  7',
          subtitle: 'Symmetric Augmented Hexatonic',
        ),
        ScaleDefinition(
          name: 'Neapolitan Minor',
          category: symmetricAndExotic,
          intervals: [0, 1, 3, 5, 7, 8, 11],
          degrees: '1  b2  b3  4  5  b6  7',
          subtitle: 'Harmonic Minor with b2',
        ),
        ScaleDefinition(
          name: 'Neapolitan Major',
          category: symmetricAndExotic,
          intervals: [0, 1, 3, 5, 7, 9, 11],
          degrees: '1  b2  b3  4  5  6  7',
          subtitle: 'Melodic Minor with b2',
        ),
        ScaleDefinition(
          name: 'Persian',
          category: symmetricAndExotic,
          intervals: [0, 1, 4, 5, 6, 8, 11],
          degrees: '1  b2  3  4  b5  b6  7',
          subtitle: 'Double Harmonic b5',
        ),
        ScaleDefinition(
          name: 'Enigmatic',
          category: symmetricAndExotic,
          intervals: [0, 1, 4, 6, 8, 10, 11],
          degrees: '1  b2  3  #4  #5  #6  7',
          subtitle: 'Verdi Enigmatic scale',
        ),
        ScaleDefinition(
          name: 'Chromatic',
          category: symmetricAndExotic,
          intervals: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
          degrees: 'All 12 semitones',
        ),
      ],
    ),
    ScaleCategory(
      id: 'seventh_arpeggios',
      name: seventhArpeggios,
      scales: [
        ScaleDefinition(
          name: 'Major 7th Arpeggio',
          category: seventhArpeggios,
          intervals: [0, 4, 7, 11],
          degrees: '1  3  5  7',
          subtitle: 'Maj7 chord tones',
        ),
        ScaleDefinition(
          name: 'Minor 7th Arpeggio',
          category: seventhArpeggios,
          intervals: [0, 3, 7, 10],
          degrees: '1  b3  5  b7',
          subtitle: 'm7 chord tones',
        ),
        ScaleDefinition(
          name: 'Dominant 7th Arpeggio',
          category: seventhArpeggios,
          intervals: [0, 4, 7, 10],
          degrees: '1  3  5  b7',
          subtitle: 'Dom7 chord tones',
        ),
        ScaleDefinition(
          name: 'Half-Diminished Arpeggio',
          category: seventhArpeggios,
          intervals: [0, 3, 6, 10],
          degrees: '1  b3  b5  b7',
          subtitle: 'm7b5 chord tones',
        ),
        ScaleDefinition(
          name: 'Diminished 7th Arpeggio',
          category: seventhArpeggios,
          intervals: [0, 3, 6, 9],
          degrees: '1  b3  b5  bb7',
          subtitle: 'dim7 symmetric chord tones',
        ),
        ScaleDefinition(
          name: 'Minor-Major 7th Arpeggio',
          category: seventhArpeggios,
          intervals: [0, 3, 7, 11],
          degrees: '1  b3  5  7',
          subtitle: 'm(maj7) chord tones',
        ),
      ],
    ),
  ];

  static final List<ScaleDefinition> allScales = List<ScaleDefinition>.unmodifiable(
    categories.expand((ScaleCategory c) => c.scales),
  );

  static final Map<String, ScaleDefinition> _byNameMap = Map<String, ScaleDefinition>.unmodifiable({
    for (final ScaleDefinition s in allScales) s.name: s,
  });

  /// Canonical names of 4-note 7th arpeggios (excluded from 6-string 3NPS).
  static final Set<String> arpeggioNames = Set<String>.unmodifiable({
    for (final ScaleDefinition s in allScales)
      if (s.category == seventhArpeggios) s.name,
  });

  static bool isArpeggio(String scaleName) => arpeggioNames.contains(scaleName);

  /// Fresh formula map keyed by canonical scale name for [ScaleEngine].
  static Map<String, List<int>> get formulas => {
        for (final ScaleDefinition s in allScales) s.name: s.intervals,
      };

  static ScaleDefinition? byName(String name) => _byNameMap[name];

  static String categoryOf(String scaleName) =>
      _byNameMap[scaleName]?.category ?? 'Other';

  /// Groups [availableNames] into [ScaleCategory] buckets while preserving the
  /// catalog order; any unknown custom scale names fall into an "Other" group.
  static List<ScaleCategory> categoriesFor(Iterable<String> availableNames) {
    final Set<String> allowed = availableNames.toSet();
    final List<ScaleCategory> grouped = [];
    final Set<String> placed = {};

    for (final ScaleCategory cat in categories) {
      final List<ScaleDefinition> matching = [
        for (final ScaleDefinition s in cat.scales)
          if (allowed.contains(s.name)) s,
      ];
      if (matching.isNotEmpty) {
        grouped.add(ScaleCategory(id: cat.id, name: cat.name, scales: matching));
        for (final ScaleDefinition s in matching) {
          placed.add(s.name);
        }
      }
    }

    final List<ScaleDefinition> extras = [
      for (final String name in availableNames)
        if (!placed.contains(name))
          ScaleDefinition(
            name: name,
            category: 'Other',
            intervals: const [],
            degrees: '',
          ),
    ];
    if (extras.isNotEmpty) {
      grouped.add(ScaleCategory(id: 'other', name: 'Other', scales: extras));
    }
    return grouped;
  }

  /// Filters [source] categories by a search query (matches scale name,
  /// subtitle/alias, category name, or degree spelling).
  static List<ScaleCategory> filter(
    String query, {
    List<ScaleCategory>? source,
    String? categoryId,
  }) {
    final String q = query.trim().toLowerCase();
    final List<ScaleCategory> base = source ?? categories;
    final List<ScaleCategory> out = [];

    for (final ScaleCategory cat in base) {
      if (categoryId != null && categoryId.isNotEmpty && cat.id != categoryId) {
        continue;
      }
      if (q.isEmpty) {
        out.add(cat);
        continue;
      }
      final bool catMatches = cat.name.toLowerCase().contains(q);
      final List<ScaleDefinition> matchedScales = catMatches
          ? cat.scales
          : [
              for (final ScaleDefinition s in cat.scales)
                if (s.name.toLowerCase().contains(q) ||
                    (s.subtitle?.toLowerCase().contains(q) ?? false) ||
                    s.degrees.toLowerCase().contains(q))
                  s,
            ];
      if (matchedScales.isNotEmpty) {
        out.add(ScaleCategory(id: cat.id, name: cat.name, scales: matchedScales));
      }
    }
    return out;
  }
}
