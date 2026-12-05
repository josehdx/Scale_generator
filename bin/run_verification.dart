// ignore_for_file: avoid_print
//
// Compares the MIDI the app generates with a ground-truth file.
//
//   dart run bin/run_verification.dart [ground_truth.json] [flutter_output.json] [toleranceMs]
//
// Defaults: ground_truth.json, flutter_output.json (what test/headless_midi_test.dart
// writes to test_agent/) and 20 ms. Files are also looked up in test_agent/, test/
// and assets/.
//
// Exit code: 0 = every ground-truth note matched, 1 = bad usage / unreadable input,
// 2 = mismatches found.
import 'dart:convert';
import 'dart:io';
import 'package:tab_generator/utils/midi_comparator.dart';

String resolvePath(String path) {
  if (File(path).existsSync()) return path;

  // Check common subdirectories if not found in root
  final candidates = [
    'test_agent/$path',
    'test/$path',
    'assets/$path',
  ];

  for (var candidate in candidates) {
    if (File(candidate).existsSync()) return candidate;
  }
  return path;
}

/// Reads a JSON list of events. Returns null (after printing why) when the file
/// is not valid JSON or not a list.
Future<List<Map<String, dynamic>>?> readEvents(File file) async {
  try {
    final Object? decoded = jsonDecode(await file.readAsString());
    if (decoded is! List) {
      stderr.writeln('Error: ${file.path} must contain a JSON list of events.');
      return null;
    }
    return [
      for (final Object? e in decoded)
        if (e is Map) Map<String, dynamic>.from(e),
    ];
  } on FormatException catch (e) {
    stderr.writeln('Error: ${file.path} is not valid JSON (${e.message}).');
    return null;
  }
}

bool isNoteEvent(Map<String, dynamic> e) => e['type'] == 'note_on' || e['type'] == 'note_off';

Future<void> main(List<String> args) async {
  final rawGtPath = args.isNotEmpty ? args[0] : 'ground_truth.json';
  // test/headless_midi_test.dart writes test_agent/flutter_output.json. The old
  // default "flutter_output_fixed.json" did not exist unless it was created by hand.
  final rawOutputPath = args.length > 1 ? args[1] : 'flutter_output.json';

  double toleranceMs = 20.0;
  if (args.length > 2) {
    final parsed = double.tryParse(args[2]);
    if (parsed == null || parsed < 0) {
      stderr.writeln('Error: tolerance must be a non-negative number of milliseconds (got "${args[2]}").');
      exitCode = 1;
      return;
    }
    toleranceMs = parsed;
  }

  final gtPath = resolvePath(rawGtPath);
  final outputPath = resolvePath(rawOutputPath);

  final gtFile = File(gtPath);
  final outputFile = File(outputPath);

  if (!await gtFile.exists() || !await outputFile.exists()) {
    stderr.writeln('Error: Could not find ground truth or output file.');
    stderr.writeln('Looked for Ground Truth at: "$gtPath"');
    stderr.writeln('Looked for Output File at:   "$outputPath"');
    exitCode = 1;
    return;
  }

  print('Loading Ground Truth: $gtPath');
  print('Loading Output File:  $outputPath');

  final allGroundTruth = await readEvents(gtFile);
  final allOutput = await readEvents(outputFile);
  if (allGroundTruth == null || allOutput == null) {
    exitCode = 1;
    return;
  }

  // Only notes are compared. Dropping everything else here (pitch bends, program
  // changes, ...) keeps the comparator from failing on entries without data1/data2.
  final groundTruth = allGroundTruth.where(isNoteEvent).toList();
  final parsedOutput = allOutput.where(isNoteEvent).toList();
  final ignored = (allGroundTruth.length - groundTruth.length) + (allOutput.length - parsedOutput.length);
  if (ignored > 0) print('Ignored $ignored non-note entries.');

  final result = MidiComparator.evaluate(
    groundTruthRaw: groundTruth,
    parsedEventsRaw: parsedOutput,
    toleranceMs: toleranceMs,
  );

  print('\n=== MIDI Parser Accuracy Check ===');
  print('Tolerance: ±${toleranceMs}ms');
  print(result);

  if (result.errorLogs.isNotEmpty) {
    print('\n--- Top 5 Discrepancies ---');
    result.errorLogs.take(5).forEach(print);
    if (result.errorLogs.length > 5) print('... and ${result.errorLogs.length - 5} more.');
    exitCode = 2;
  }
}
