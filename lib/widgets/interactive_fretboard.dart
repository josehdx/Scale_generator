// [atomic:ui_honesty_stage4_of_5]
// [atomic:ui_honesty_stage1_of_4]
// [atomic:patch_stage_c]
import 'package:flutter/material.dart';
import '../scale_engine.dart';

class InteractiveFretboard extends StatelessWidget {
  final ScaleEngine engine;
  final String selectedKey;
  final String selectedScale;
  final int startFret;
  final String selectedTuning;
  final ValueNotifier<Map<String, dynamic>?>? activeNoteNotifier;
  final bool isManualMode;
  final ScrollController? scrollController;
  final Function(String newKey, int stringNum, int fretNum) onNoteTapped;

  /// Called with the MIDI pitch of a tapped cell so the app can play it.
  final void Function(int pitch)? onPlayNote;

  /// Show flats (Db, Eb ...) instead of sharps (C#, D# ...).
  final bool useFlats;

  /// Optional active generation zone (`stringNum -> Set<fretNum>`). When
  /// non-null in scale mode, in-scale notes inside this zone glow at full
  /// brightness while out-of-zone scale notes render dimmed for orientation.
  final Map<int, Set<int>>? activeZoneFrets;

  /// Optional authored manual frets (`stringNum -> Set<fretNum>`). In Manual
  /// Entry, all fret cells render as neutral slate input pads while authored
  /// notes highlight in teal instead of painting all 150 frets scale-blue.
  final Map<int, Set<int>>? manualAuthoredFrets;

  static const List<String> _sharpNames = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
  static const List<String> _flatNames = ['C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B'];
  static const Set<int> _markerFrets = {3, 5, 7, 9, 12, 15, 17, 19, 21, 24};

  const InteractiveFretboard({
    super.key,
    required this.engine,
    required this.selectedKey,
    required this.selectedScale,
    required this.startFret,
    required this.selectedTuning,
    this.activeNoteNotifier,
    this.isManualMode = false,
    this.scrollController,
    required this.onNoteTapped,
    this.onPlayNote,
    this.useFlats = false,
    this.activeZoneFrets,
    this.manualAuthoredFrets,
  });

  @override
  Widget build(BuildContext context) {
    engine.setTuning(selectedTuning);
    final Set<int> scaleFormula = (engine.scaleFormulas[selectedScale] ?? const <int>[]).toSet();
    final int rootPitch = engine.noteMap[selectedKey] ?? 0;
    final bool suppressRootHighlight = isManualMode || selectedScale == 'Chromatic';

    return Container(
      height: 225,
      decoration: BoxDecoration(
        color: Colors.brown.shade900,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.shade700, width: 2),
      ),
      child: SingleChildScrollView(
        controller: scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 6 GUITAR STRINGS
            ...List.generate(6, (stringIndex) {
              int stringNum = stringIndex + 1;
              int openPitch = engine.openStrings[stringNum]!;
              final Set<int>? activeFretsOnString = activeZoneFrets?[stringNum];
              final Set<int>? authoredFretsOnString = manualAuthoredFrets?[stringNum];

              return Row(
                children: List.generate(25, (fretNum) {
                  int notePitch = (openPitch + fretNum) % 12;
                  int interval = (notePitch - rootPitch + 12) % 12;

                  final bool isInScale = isManualMode ? false : scaleFormula.contains(interval);
                  final bool isRoot = suppressRootHighlight ? false : interval == 0;
                  final bool isManualAuthored =
                      isManualMode && (authoredFretsOnString?.contains(fretNum) ?? false);
                  final bool isInActiveZone = isManualMode ||
                      activeZoneFrets == null ||
                      (activeFretsOnString?.contains(fretNum) ?? false);

                  final String noteName = _sharpNames[notePitch];
                  final String shownName = useFlats ? _flatNames[notePitch] : noteName;

                  return Semantics(
                    button: true,
                    selected: isManualAuthored,
                    label: 'String $stringNum Fret $fretNum $shownName',
                    child: GestureDetector(
                      key: ValueKey<String>('fret_cell_${stringNum}_$fretNum'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        onPlayNote?.call(openPitch + fretNum);
                        onNoteTapped(noteName, stringNum, fretNum);
                      },
                      child: Container(
                        width: fretNum == 0 ? 36 : 46,
                        height: 32,
                        decoration: BoxDecoration(
                          border: Border(
                            right: BorderSide(
                              color: Colors.grey.shade400,
                              width: fretNum == 0 ? 4 : 2,
                            ),
                            bottom: BorderSide(
                              color: Colors.grey.shade600,
                              width: 1.5,
                            ),
                          ),
                        ),
                        child: Center(
                          child: activeNoteNotifier == null
                              ? _buildFretNote(
                                  isInScale,
                                  isRoot,
                                  false,
                                  false,
                                  false,
                                  shownName,
                                  isInActiveZone: isInActiveZone,
                                  isManualPad: isManualMode,
                                  isManualAuthored: isManualAuthored,
                                )
                              : ValueListenableBuilder<Map<String, dynamic>?>(
                                  valueListenable: activeNoteNotifier!,
                                  builder: (context, noteData, _) {
                                    bool isActive = false;
                                    bool isPreview = false;
                                    bool isThisAccent = false;

                                    if (noteData != null) {
                                      bool isPreviewMode = noteData['isPreview'] as bool;

                                      int? activeStr = isPreviewMode ? null : noteData['string'];
                                      int? activeFrt = isPreviewMode ? null : noteData['fret'];
                                      int? prevStr = isPreviewMode ? noteData['string'] : null;
                                      int? prevFrt = isPreviewMode ? noteData['fret'] : null;

                                      isActive = (activeStr == stringNum && activeFrt == fretNum);
                                      isPreview = (prevStr == stringNum && prevFrt == fretNum);
                                      isThisAccent = noteData['isAccent'] ?? false;
                                    }

                                    return _buildFretNote(
                                      isInScale,
                                      isRoot,
                                      isActive,
                                      isPreview,
                                      isThisAccent,
                                      shownName,
                                      isInActiveZone: isInActiveZone,
                                      isManualPad: isManualMode,
                                      isManualAuthored: isManualAuthored,
                                    );
                                  },
                                ),
                        ),
                      ),
                    ),
                  );
                }),
              );
            }),

            // FRET NUMBER REFERENCE ROW (0 to 24)
            Container(
              color: Colors.black45,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: List.generate(25, (fretNum) {
                  final bool isMarker = _markerFrets.contains(fretNum);

                  return Container(
                    width: fretNum == 0 ? 36 : 46,
                    alignment: Alignment.center,
                    child: Text(
                      fretNum == 0 ? "Nut" : "$fretNum",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: isMarker ? FontWeight.bold : FontWeight.normal,
                        color: isMarker ? Colors.amberAccent : Colors.grey.shade400,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFretNote(
    bool isInScale,
    bool isRoot,
    bool isActive,
    bool isPreview,
    bool isAccent,
    String noteName, {
    bool isInActiveZone = true,
    bool isManualPad = false,
    bool isManualAuthored = false,
  }) {
    Color noteColor = Colors.grey.shade800;
    Color textColor = Colors.white38;

    if (isManualPad) {
      noteColor = isManualAuthored ? Colors.teal.shade600 : Colors.blueGrey.shade800;
      textColor = isManualAuthored ? Colors.white : Colors.white70;
    } else {
      if (isInScale) {
        noteColor = isInActiveZone
            ? Colors.blueAccent
            : Colors.blueAccent.withValues(alpha: 0.28);
        textColor = isInActiveZone ? Colors.white : Colors.white54;
      }
      if (isRoot) {
        noteColor = isInActiveZone
            ? Colors.redAccent
            : Colors.redAccent.withValues(alpha: 0.30);
        textColor = isInActiveZone ? Colors.white : Colors.white60;
      }
    }

    if (isActive) {
      noteColor = isAccent ? Colors.orangeAccent : Colors.greenAccent;
      textColor = Colors.black;
    }
    if (isPreview) {
      noteColor = isAccent ? Colors.pinkAccent : Colors.purpleAccent.shade200;
      textColor = Colors.white;
    }

    final bool emphasize = ((isInScale || isRoot) && isInActiveZone) ||
        isManualAuthored ||
        isActive ||
        isPreview;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: noteColor,
        shape: BoxShape.circle,
        boxShadow: (isActive || isPreview)
            ? [BoxShadow(color: noteColor, blurRadius: 6)]
            : [],
      ),
      child: Text(
        noteName,
        style: TextStyle(
          fontSize: 10,
          fontWeight: emphasize ? FontWeight.bold : FontWeight.normal,
          color: textColor,
        ),
      ),
    );
  }
}
