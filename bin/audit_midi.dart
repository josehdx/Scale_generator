// ignore_for_file: avoid_print
//
// Deep audit of the MIDI the app generates against a ground-truth file.
//
//   dart run bin/audit_midi.dart <ground_truth.json> <flutter_output.json>
//
// Exit code: 0 = no problems, 1 = bad usage / unreadable input, 2 = problems found.
import 'dart:convert';
import 'dart:io';

/// One note event of the JSON that test/headless_midi_test.dart writes
/// (keys: time_ms, type, channel, data1 = pitch, data2 = velocity).
class MidiEvent {
  final double timeMs;
  final String type;
  final int channel;
  final int pitch;
  final int velocity;

  const MidiEvent({
    required this.timeMs,
    required this.type,
    required this.channel,
    required this.pitch,
    required this.velocity,
  });

  /// Null for anything that is not a well-formed note_on / note_off entry
  /// (pitch bends, program changes, ... are ignored instead of crashing).
  static MidiEvent? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final Object? type = raw['type'];
    if (type != 'note_on' && type != 'note_off') return null;
    final Object? time = raw['time_ms'];
    final Object? channel = raw['channel'];
    final Object? data1 = raw['data1'];
    final Object? data2 = raw['data2'];
    if (time is! num || channel is! num || data1 is! num || data2 is! num) return null;
    return MidiEvent(
      timeMs: time.toDouble(),
      type: type as String,
      channel: channel.toInt(),
      pitch: data1.toInt(),
      velocity: data2.toInt(),
    );
  }

  bool get isNoteOn => type == 'note_on' && velocity > 0;
  bool get isNoteOff => type == 'note_off' || (type == 'note_on' && velocity == 0);
}

/// Note-on events sorted by time, so "is there a note within +-window of t?"
/// is a binary search instead of a scan of the whole file.
class NoteOnIndex {
  static const double _eps = 1e-6;

  final List<MidiEvent> events;
  final List<double> times;

  NoteOnIndex._(this.events) : times = [for (final MidiEvent e in events) e.timeMs];

  factory NoteOnIndex(List<MidiEvent> all) {
    final List<MidiEvent> noteOns = all.where((MidiEvent e) => e.isNoteOn).toList()
      ..sort((MidiEvent a, MidiEvent b) => a.timeMs.compareTo(b.timeMs));
    return NoteOnIndex._(noteOns);
  }

  /// First index whose time is >= [x].
  int _lowerBound(double x) {
    int lo = 0;
    int hi = times.length;
    while (lo < hi) {
      final int mid = (lo + hi) >> 1;
      if (times[mid] < x) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  /// Note-ons with |time - t| <= window (the exact test the old code used; the
  /// epsilon only widens the search range so rounding at the edges cannot drop one).
  List<MidiEvent> within(double t, double window) {
    final List<MidiEvent> out = [];
    for (int i = _lowerBound(t - window - _eps); i < events.length && times[i] - t <= window + _eps; i++) {
      if ((times[i] - t).abs() <= window) out.add(events[i]);
    }
    return out;
  }

  bool anyWithin(double t, double window) => within(t, window).isNotEmpty;

  /// The note-on closest in time to [t], or null when none is within [maxDistance].
  MidiEvent? nearest(double t, double maxDistance) {
    if (times.isEmpty) return null;
    final int i = _lowerBound(t);
    MidiEvent? best;
    double bestDelta = double.infinity;
    for (final int k in [i - 1, i]) {
      if (k < 0 || k >= times.length) continue;
      final double delta = (times[k] - t).abs();
      if (delta < bestDelta) {
        bestDelta = delta;
        best = events[k];
      }
    }
    return bestDelta <= maxDistance ? best : null;
  }
}

/// Reads [path]; returns the note events and how many entries were skipped.
({List<MidiEvent> events, int skipped})? loadEvents(String path) {
  try {
    final Object? decoded = jsonDecode(File(path).readAsStringSync());
    if (decoded is! List) {
      stderr.writeln('Error: $path must contain a JSON list of events.');
      return null;
    }
    final List<MidiEvent> events = [];
    int skipped = 0;
    for (final Object? raw in decoded) {
      final MidiEvent? e = MidiEvent.tryParse(raw);
      if (e == null) {
        skipped++;
      } else {
        events.add(e); // file order is kept: the tie audit depends on it
      }
    }
    return (events: events, skipped: skipped);
  } on FormatException catch (e) {
    stderr.writeln('Error: $path is not valid JSON (${e.message}).');
    return null;
  }
}

void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln('Usage: dart run bin/audit_midi.dart <ground_truth.json> <flutter_output.json>');
    exitCode = 1;
    return;
  }

  if (!File(args[0]).existsSync() || !File(args[1]).existsSync()) {
    stderr.writeln('Error: One or both files not found.');
    exitCode = 1;
    return;
  }

  final gt = loadEvents(args[0]);
  final fl = loadEvents(args[1]);
  if (gt == null || fl == null) {
    exitCode = 1;
    return;
  }

  print('\n=== DEEP AUDIT LOG ===');
  print('Ground truth: ${gt.events.length} note events (${gt.skipped} other entries ignored)');
  print('Flutter:      ${fl.events.length} note events (${fl.skipped} other entries ignored)');

  final NoteOnIndex gtOn = NoteOnIndex(gt.events);
  final NoteOnIndex flOn = NoteOnIndex(fl.events);

  int problems = 0;
  problems += _auditDuplicateTies(fl.events);
  problems += _auditTuningInversions(gtOn, flOn);
  problems += _auditDroppedNotes(gtOn, flOn);
  problems += _auditSpuriousNotes(gtOn, flOn);
  _auditTimingDrift(gtOn, flOn);

  print('\n=== RESULT: ${problems == 0 ? 'no problems found' : '$problems problem(s) found'} ===');
  if (problems > 0) exitCode = 2;
}

/// Returns the number of problems found.
int _auditDuplicateTies(List<MidiEvent> flEvents) {
  print('\n--- 1. DUPLICATE NOTES (TIE FAILURES) ---');
  print('Hunting for note_on events fired while the same pitch is already active...');

  final Map<String, double> activeNotes = {};
  int duplicateCount = 0;

  for (final MidiEvent ev in flEvents) {
    final String key = '${ev.channel}_${ev.pitch}';

    if (ev.isNoteOn) {
      if (activeNotes.containsKey(key)) {
        duplicateCount++;
        if (duplicateCount <= 10) {
          print(' DUPLICATE TIE: Ch=${ev.channel} Pitch=${ev.pitch} fired at ${ev.timeMs}ms, but was already turned ON at ${activeNotes[key]}ms without a note_off!');
        }
      }
      activeNotes[key] = ev.timeMs;
    } else if (ev.isNoteOff) {
      activeNotes.remove(key);
    }
  }

  if (duplicateCount > 10) print(' ...and ${duplicateCount - 10} more duplicate tie errors.');
  if (duplicateCount == 0) print(' -> No duplicate tie errors found.');
  return duplicateCount;
}

int _auditTuningInversions(NoteOnIndex gtOn, NoteOnIndex flOn) {
  print('\n--- 2. PITCH MISMATCHES (TUNING INVERSIONS) ---');
  print('Hunting for notes that fired at the EXACT same time, but on the wrong pitch...');

  int mismatchCount = 0;

  for (final MidiEvent gt in gtOn.events) {
    // Every Flutter note_on within 5ms of this ground-truth note.
    final List<MidiEvent> simultaneousFl = flOn.within(gt.timeMs, 5.0);

    // If none of the simultaneous notes has the ground-truth pitch, it is a tuning issue.
    if (simultaneousFl.isNotEmpty && !simultaneousFl.any((MidiEvent fl) => fl.pitch == gt.pitch)) {
      mismatchCount++;
      if (mismatchCount <= 10) {
        print(' TUNING MISMATCH @ ${gt.timeMs}ms: Ground Truth expected Pitch=${gt.pitch}, but Flutter output played Pitch(es)=${simultaneousFl.map((MidiEvent e) => e.pitch).toList()}');
      }
    }
  }

  if (mismatchCount > 10) print(' ...and ${mismatchCount - 10} more tuning pitch mismatches.');
  if (mismatchCount == 0) print(' -> No tuning mismatches found.');
  return mismatchCount;
}

int _auditDroppedNotes(NoteOnIndex gtOn, NoteOnIndex flOn) {
  print('\n--- 3. COMPLETELY DROPPED NOTES ---');
  print('Hunting for Ground Truth notes where Flutter output has NO events at that timestamp...');

  int droppedCount = 0;

  for (final MidiEvent gt in gtOn.events) {
    // Did Flutter produce ANY note_on within a wide 50ms window?
    if (!flOn.anyWithin(gt.timeMs, 50.0)) {
      droppedCount++;
      if (droppedCount <= 10) {
        print(' DEAD SILENCE @ ${gt.timeMs}ms: GT expected Pitch=${gt.pitch} Ch=${gt.channel}, but Flutter output is completely silent in this window.');
      }
    }
  }

  if (droppedCount > 10) print(' ...and ${droppedCount - 10} more completely dropped notes.');
  if (droppedCount == 0) print(' -> No completely dropped notes found.');
  return droppedCount;
}

/// The mirror image of the dropped-notes check: notes Flutter plays where the
/// ground truth has none (extra / spurious notes).
int _auditSpuriousNotes(NoteOnIndex gtOn, NoteOnIndex flOn) {
  print('\n--- 4. SPURIOUS NOTES ---');
  print('Hunting for Flutter notes where the Ground Truth has NO events at that timestamp...');

  int spuriousCount = 0;

  for (final MidiEvent fl in flOn.events) {
    if (!gtOn.anyWithin(fl.timeMs, 50.0)) {
      spuriousCount++;
      if (spuriousCount <= 10) {
        print(' EXTRA NOTE @ ${fl.timeMs}ms: Flutter played Pitch=${fl.pitch} Ch=${fl.channel}, but the Ground Truth is silent in this window.');
      }
    }
  }

  if (spuriousCount > 10) print(' ...and ${spuriousCount - 10} more spurious notes.');
  if (spuriousCount == 0) print(' -> No spurious notes found.');
  return spuriousCount;
}

/// Splits the "dropped" notes of check 3 into notes that exist in the Flutter
/// output but at a different time (drift) and notes that are really missing.
///
/// Read the offsets as a clue, not proof: in a repetitive riff the same pitch
/// comes back every few hundred ms, so a lone match can be a different note.
/// What is meaningful is a CLUSTER of identical offsets (see the histogram).
void _auditTimingDrift(NoteOnIndex gtOn, NoteOnIndex flOn) {
  print('\n--- 5. DROPPED NOTES: SHIFTED IN TIME OR REALLY MISSING? ---');
  print('For each dropped note, looking for the same pitch within +-300ms in the Flutter output...');

  const double radius = 300.0;
  final Map<int, List<MidiEvent>> byPitch = {};
  for (final MidiEvent fl in flOn.events) {
    byPitch.putIfAbsent(fl.pitch, () => <MidiEvent>[]).add(fl);
  }
  final Map<int, NoteOnIndex> flByPitch = {
    for (final MapEntry<int, List<MidiEvent>> e in byPitch.entries) e.key: NoteOnIndex(e.value),
  };

  int shifted = 0;
  int missing = 0;
  final Map<int, int> histogram = {}; // offset rounded to 5ms -> count

  for (final MidiEvent gt in gtOn.events) {
    if (flOn.anyWithin(gt.timeMs, 50.0)) continue; // not a dropped note

    final MidiEvent? near = flByPitch[gt.pitch]?.nearest(gt.timeMs, radius);
    if (near == null) {
      missing++;
      if (missing <= 10) {
        print(' MISSING @ ${gt.timeMs}ms: Pitch=${gt.pitch} has no Flutter note within ${radius.toInt()}ms.');
      }
    } else {
      shifted++;
      final double offset = near.timeMs - gt.timeMs;
      final int bucket = (offset / 5).round() * 5;
      histogram[bucket] = (histogram[bucket] ?? 0) + 1;
      if (shifted <= 10) {
        print(' SHIFTED @ ${gt.timeMs}ms: Pitch=${gt.pitch} is in the Flutter output at ${near.timeMs}ms (${offset >= 0 ? '+' : ''}${offset.toStringAsFixed(1)}ms).');
      }
    }
  }

  if (shifted > 10) print(' ...and ${shifted - 10} more shifted notes.');
  print(' -> Shifted (same pitch nearby): $shifted   Really missing: $missing');
  if (histogram.isNotEmpty) {
    final List<MapEntry<int, int>> top = histogram.entries.toList()
      ..sort((MapEntry<int, int> a, MapEntry<int, int> b) => b.value.compareTo(a.value));
    print(' Most common offsets (ms, count): ${top.take(5).map((MapEntry<int, int> e) => '${e.key >= 0 ? '+' : ''}${e.key}: ${e.value}').join(',  ')}');
  }
}
