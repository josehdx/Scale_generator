// [atomic:patch_stage_a]
import 'dart:convert';

import 'package:archive/archive.dart';

import '../models/lick_preset.dart';
import '../scale_engine.dart';
import '../utils/tab_sequence_builder.dart';

/// Builds a minimal, valid Guitar Pro 7/8 (`.gp`) file from a studio preset and
/// the note sequence [TabSequenceBuilder.buildSequenceForPreset] produced for
/// it — the same data the ASCII tab and playback are built from.
///
/// This is a ONE-WAY writer for a single track. It captures exactly what the
/// studio shows: notes, string/fret, tuning, tempo, rhythm and bar grouping.
/// It does not write bends, slides, hopo, ties or harmonics, because the
/// studio's own generator never produces those (only the Guitar Pro IMPORTER,
/// used by the GP Viewer, has to understand them).
///
/// `GpxParserService.parseGpifXml` can read the XML this writes back
/// (see test/gp_writer_service_test.dart), which is the main way this was
/// checked without running the app.
class GpWriterService {
  GpWriterService._();

  /// One GPIF `<NoteValue>` and how many quarter notes it lasts. Mirrors
  /// TabSequenceBuilder's own `_beatsOf` table (Quarter/8th/16th/32nd), so a
  /// bar written here always matches the durations the studio actually used.
  static const Map<String, (String xmlName, double quarters)> _noteValues = {
    'Quarter': ('Quarter', 1.0),
    '8th': ('Eighth', 0.5),
    '16th': ('16th', 0.25),
    '32nd': ('32nd', 0.125),
  };

  /// A filesystem-safe `.gp` file name for [preset].
  static String fileNameFor(LickPreset preset) {
    final String trimmed = preset.name.trim();
    final String safe = (trimmed.isEmpty ? 'Untitled Lick' : trimmed)
        .replaceAll(RegExp(r'[^a-zA-Z0-9 _-]'), '')
        .replaceAll(RegExp(r'\s+'), '_');
    return '${safe.isEmpty ? 'Untitled_Lick' : safe}.gp';
  }

  /// The raw bytes of a `.gp` file (a zip archive containing `Content/score.gpif`)
  /// for [preset], built from [sequence] (as `buildSequenceForPreset` returns:
  /// `[-1, -1]` entries are rests) using [builder]'s rhythm parsing and the
  /// tuning of [preset]. [builder]'s engine tuning is changed to match the
  /// preset and left that way, matching how the rest of the app uses the
  /// shared engine.
  static List<int> build(LickPreset preset, List<List<int>> sequence, TabSequenceBuilder builder) {
    final String xml = buildGpifXml(preset, sequence, builder);
    final List<int> bytes = utf8.encode(xml);
    final Archive archive = Archive()..addFile(ArchiveFile('Content/score.gpif', bytes.length, bytes));
    final List<int>? zipped = ZipEncoder().encode(archive);
    if (zipped == null) throw StateError('Could not create the .gp archive.');
    return zipped;
  }

  /// The GPIF XML on its own (no zipping), so it can be parsed back and
  /// checked directly in tests.
  static String buildGpifXml(LickPreset preset, List<List<int>> sequence, TabSequenceBuilder builder) {
    final ScaleEngine engine = builder.engine;
    engine.setTuning(preset.tuning);

    final List<String> pattern = builder.parsePatternString(preset.rhythm, customRhythmOverride: preset.customRhythmString);
    final List<String> noteNames = [
      for (int i = 0; i < sequence.length; i++)
        _perNoteRhythmName(sequence[i]) ??
            (pattern.isEmpty ? '16th' : pattern[i % pattern.length]),
    ];

    final int? autoNotes = preset.system == 'Manual Entry' ? null : builder.autoBarNotes(preset);
    int notesPerBar = builder.calculateNotesPerMeasure(
      preset.timeSignature,
      preset.rhythm,
      customRhythm: preset.customRhythmString,
      autoNotes: autoNotes,
    );
    if (notesPerBar <= 0) notesPerBar = 16;

    final StringBuffer notesXml = StringBuffer();
    final StringBuffer beatsXml = StringBuffer();
    final StringBuffer voicesXml = StringBuffer();
    final StringBuffer barsXml = StringBuffer();
    final StringBuffer masterBarsXml = StringBuffer();
    int noteId = 0;
    int beatId = 0;

    // One bar's worth of beats/notes XML, plus its length in quarter notes so
    // the <Time> signature always matches exactly what was written (so this
    // file passes the same "every bar sums to its length" check the GP
    // IMPORTER's own tests use).
    void writeBar(int barIndex, int start, int end) {
      final List<int> beatIdsThisBar = [];
      double barQuarters = 0.0;
      for (int i = start; i < end; i++) {
        final List<int> note = sequence[i];
        final (String xmlNoteValue, double quarters) = _noteValues[noteNames[i]] ?? _noteValues['16th']!;
        barQuarters += quarters;
        final bool isRest = note[0] < 1 || note[0] > 6;
        String notesRef = '';
        if (!isRest) {
          final int stringIndex = 6 - note[0]; // GPIF: 0 = lowest string; our string 1 = highest.
          final int midi = (engine.openStrings[note[0]] ?? 0) + note[1];
          notesXml.write('<Note id="$noteId"><Properties>'
              '<Property name="String"><String>$stringIndex</String></Property>'
              '<Property name="Fret"><Fret>${note[1]}</Fret></Property>'
              '<Property name="Midi"><Midi>$midi</Midi></Property>'
              '</Properties></Note>');
          notesRef = '<Notes>$noteId</Notes>';
          noteId++;
        }
        final String rhythmId = switch (xmlNoteValue) {
          'Quarter' => 'q',
          'Eighth' => 'e',
          '16th' => 's',
          _ => 't',
        };
        beatsXml.write('<Beat id="$beatId"><Rhythm ref="$rhythmId"/>$notesRef</Beat>');
        beatIdsThisBar.add(beatId);
        beatId++;
      }
      voicesXml.write('<Voice id="$barIndex"><Beats>${beatIdsThisBar.join(' ')}</Beats></Voice>');
      barsXml.write('<Bar id="$barIndex"><Voices>$barIndex -1 -1 -1</Voices></Bar>');
      masterBarsXml.write('<MasterBar><Time>${_timeSigFor(barQuarters)}</Time><Bars>$barIndex</Bars></MasterBar>');
    }

    if (sequence.isEmpty) {
      // An empty tab still needs one bar to be a valid, openable file. The bar
      // must actually CONTAIN a bar's worth of rhythm (four quarter-rests), not
      // just claim to be 4/4 with no beats: a declared length with nothing to
      // back it up is not a bar any reader, including this app's own, can trust.
      final List<int> restBeatIds = [];
      for (int i = 0; i < 4; i++) {
        beatsXml.write('<Beat id="$beatId"><Rhythm ref="q"/></Beat>');
        restBeatIds.add(beatId);
        beatId++;
      }
      voicesXml.write('<Voice id="0"><Beats>${restBeatIds.join(' ')}</Beats></Voice>');
      masterBarsXml.write('<MasterBar><Time>4/4</Time><Bars>0</Bars></MasterBar>');
      barsXml.write('<Bar id="0"><Voices>0 -1 -1 -1</Voices></Bar>');
    } else {
      int barIndex = 0;
      for (int start = 0; start < sequence.length; start += notesPerBar) {
        writeBar(barIndex, start, (start + notesPerBar).clamp(0, sequence.length));
        barIndex++;
      }
    }

    final List<int> pitches = [for (int s = 6; s >= 1; s--) engine.openStrings[s] ?? 0];
    final String rawTitle = preset.name.trim().isEmpty ? 'Untitled Lick' : preset.name.trim();
    final String safeTitle = rawTitle.replaceAll(']]>', ']]]]><![CDATA[>');

    return '<?xml version="1.0" encoding="utf-8"?><GPIF>'
        '<Score><Title><![CDATA[$safeTitle]]></Title>'
        '<Artist><![CDATA[Tab Generator Studio]]></Artist></Score>'
        '<MasterTrack><Tracks>0</Tracks>'
        '<Automations><Automation><Type>Tempo</Type><Linear>false</Linear><Bar>0</Bar>'
        '<Position>0</Position><Visible>true</Visible><Value>${preset.tempo} 2</Value></Automation></Automations>'
        '</MasterTrack>'
        '<Tracks><Track id="0"><Name><![CDATA[$safeTitle]]></Name>'
        '<Staves><Staff id="0"><Properties>'
        '<Property name="Tuning"><Pitches>${pitches.join(' ')}</Pitches></Property>'
        '<Property name="CapoFret"><Fret>0</Fret></Property>'
        '</Properties></Staff></Staves></Track></Tracks>'
        '<MasterBars>$masterBarsXml</MasterBars>'
        '<Bars>$barsXml</Bars>'
        '<Voices>$voicesXml</Voices>'
        '<Beats>$beatsXml</Beats>'
        '<Notes>$notesXml</Notes>'
        '<Rhythms>'
        '<Rhythm id="q"><NoteValue>Quarter</NoteValue></Rhythm>'
        '<Rhythm id="e"><NoteValue>Eighth</NoteValue></Rhythm>'
        '<Rhythm id="s"><NoteValue>16th</NoteValue></Rhythm>'
        '<Rhythm id="t"><NoteValue>32nd</NoteValue></Rhythm>'
        '</Rhythms></GPIF>';
  }

  /// Expresses [quarters] as `numerator/denominator`, preferring the coarsest
  /// denominator (4) that is exact, e.g. 7.0 -> "7/4", 1.5 -> "3/8". All note
  /// values this writer uses (down to a 32nd) are exact at denominator 32, so
  /// this always finds a match and never needs to round away real notes.
  static String? _perNoteRhythmName(List<int> note) {
    if (note.length <= 2) return null;
    if (note[2] == 1) return '8th';
    if (note[2] == 2) return 'Quarter';
    return null;
  }

  static String _timeSigFor(double quarters) {
    for (final int den in [4, 8, 16, 32]) {
      final double numerator = quarters * (den / 4);
      final int rounded = numerator.round();
      if ((numerator - rounded).abs() < 1e-6 && rounded > 0) return '$rounded/$den';
    }
    final int numerator = (quarters * 8).round().clamp(1, 1 << 20);
    return '$numerator/32';
  }
}
