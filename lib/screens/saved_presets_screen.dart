// [atomic:ui_honesty_stage3_of_5]
// [atomic:policy_exclusions_stage2]
// [atomic:patch_stage_c]
// [atomic:patch_stage_a]
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/lick_preset.dart';
import '../models/preset_sanitizer.dart';
import '../services/preset_storage_service.dart';

class SavedPresetsScreen extends StatefulWidget {
  final List<LickPreset> savedPresets;
  final String? activePreviewId;
  final bool isPreviewPlaying;
  final bool isPreviewLooping;
  final Function(LickPreset) onPlayPreview;
  final VoidCallback onStopPreview;
  final VoidCallback onTogglePreviewLoop;
  final Function(LickPreset) onLoadPreset;
  final Function(List<String>) onDeletePresets;
  final Function(String, String) onRenamePreset;
  final Function(List<LickPreset>) onExportPresets;

  /// Exports a single preset's generated tab as a Guitar Pro (.gp) file.
  final Function(LickPreset)? onExportGp;
  final Function(int, int) onReorderPresets;
  final VoidCallback onImport;
  final void Function(String, int)? onUpdateTempo;
  final PresetStorageService? storageService;
  final String initialSortBy;
  final bool initialSortAscending;

  /// Called whenever the sort choice (dropdown or ascending/descending) changes,
  /// so the caller can persist it and it is restored next time the app opens.
  final void Function(String sortBy, bool ascending)? onSortChanged;

  const SavedPresetsScreen({
    super.key,
    required this.savedPresets,
    this.activePreviewId,
    required this.isPreviewPlaying,
    required this.isPreviewLooping,
    required this.onPlayPreview,
    required this.onStopPreview,
    required this.onTogglePreviewLoop,
    required this.onLoadPreset,
    required this.onDeletePresets,
    required this.onRenamePreset,
    required this.onExportPresets,
    this.onExportGp,
    required this.onReorderPresets,
    required this.onImport,
    this.onUpdateTempo,
    this.storageService,
    this.initialSortBy = 'Creation Date',
    this.initialSortAscending = true,
    this.onSortChanged,
  });

  @override
  State<SavedPresetsScreen> createState() => _SavedPresetsScreenState();
}

class _SavedPresetsScreenState extends State<SavedPresetsScreen> with AutomaticKeepAliveClientMixin {
  final Set<String> _selectedIds = {};
  final Map<String, GlobalKey> _itemKeys = {};
  final Map<String, bool> _validationCache = {};
  late PresetStorageService _storageService;
  late String _sortBy;
  late bool _isAscending;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  /// True once a parent-driven change to initialSortBy/initialSortAscending has
  /// been applied. Needed because this State is created once, before the sort
  /// preference finishes loading from disk (PageView builds this screen eagerly
  /// and AutomaticKeepAliveClientMixin never recreates it), so initState() runs
  /// with the default values and the real preference arrives later as a prop
  /// change. Applied only once, so a sort choice the user makes afterwards is
  /// never overwritten by an unrelated parent rebuild.
  bool _appliedInitialSortPrefs = false;

  List<LickPreset> get _sortedPresets {
    return PresetStorageService.sortPresets(
      widget.savedPresets,
      sortBy: _sortBy,
      ascending: _isAscending,
    );
  }

  /// The sorted list narrowed to presets whose name contains the search text
  /// (case-insensitive). This is what the list itself renders; "Export All"
  /// still means every preset, search or not, since it is a backup action.
  List<LickPreset> get _filteredPresets {
    final String q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _sortedPresets;
    return _sortedPresets.where((p) => p.name.toLowerCase().contains(q)).toList();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _sortBy = widget.initialSortBy;
    _isAscending = widget.initialSortAscending;
    _storageService = widget.storageService ?? PresetStorageService();
    _rebuildValidationCache();
  }

  @override
  void didUpdateWidget(covariant SavedPresetsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.storageService != null) {
      _storageService = widget.storageService!;
    }

    if (!_appliedInitialSortPrefs &&
        (oldWidget.initialSortBy != widget.initialSortBy || oldWidget.initialSortAscending != widget.initialSortAscending)) {
      _appliedInitialSortPrefs = true;
      _sortBy = widget.initialSortBy;
      _isAscending = widget.initialSortAscending;
    }
    
    if (widget.savedPresets != oldWidget.savedPresets) {
      _rebuildValidationCache();
      
      // [FIX]: Memory Leak Resolution. Clear orphaned GlobalKeys from map.
      final currentIds = widget.savedPresets.map((p) => p.id).toSet();
      _itemKeys.removeWhere((key, _) => !currentIds.contains(key));
    }

    if (widget.activePreviewId != oldWidget.activePreviewId && widget.activePreviewId != null) {
      _scrollToActivePreview();
    }
  }

  void _rebuildValidationCache() {
    _validationCache.clear();
    for (var preset in widget.savedPresets) {
      final (_, issues) = PresetSanitizer.validateAndSanitize(preset);
      _validationCache[preset.id] = issues.isNotEmpty;
    }
  }

  void _scrollToActivePreview() {
    final key = _itemKeys[widget.activePreviewId];
    if (key != null && key.currentContext != null) {
      Scrollable.ensureVisible(
        key.currentContext!,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedIds.clear();
    });
  }

  void _explainDisabledPresetAction(String message) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _handlePlayStop() {
    if (widget.isPreviewPlaying) {
      widget.onStopPreview();
    } else {
      final list = _filteredPresets;
      if (list.isEmpty) return;
      if (widget.activePreviewId != null) {
        final preset = list.firstWhere(
          (p) => p.id == widget.activePreviewId,
          orElse: () => list.first,
        );
        widget.onPlayPreview(preset);
      } else {
        widget.onPlayPreview(list.first);
      }
    }
  }

  void _handleNext() {
    final list = _filteredPresets;
    if (list.isEmpty) return;
    int idx = list.indexWhere((p) => p.id == widget.activePreviewId);
    if (idx == -1 || idx == list.length - 1) {
      widget.onPlayPreview(list.first);
    } else {
      widget.onPlayPreview(list[idx + 1]);
    }
  }

  void _handlePrev() {
    final list = _filteredPresets;
    if (list.isEmpty) return;
    int idx = list.indexWhere((p) => p.id == widget.activePreviewId);
    if (idx == -1 || idx == 0) {
      widget.onPlayPreview(list.last);
    } else {
      widget.onPlayPreview(list[idx - 1]);
    }
  }

  /// Deleting presets cannot be undone, so ask first.
  Future<void> _confirmDelete(List<String> ids) async {
    if (ids.isEmpty) return;
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ids.length == 1 ? 'Delete this preset?' : 'Delete ${ids.length} presets?'),
        content: const Text('This cannot be undone. Export them first if you want a backup.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      widget.onDeletePresets(ids);
      _clearSelection();
    }
  }

  Future<void> _showRenameDialog(BuildContext context, LickPreset preset) async {
    final String? newName = await showDialog<String>(
      context: context,
      builder: (_) => _RenamePresetDialog(initialName: preset.name),
    );
    if (!mounted || newName == null || newName.isEmpty) return;
    widget.onRenamePreset(preset.id, newName);
  }

  Future<void> _updatePresetTempo(LickPreset preset, int newTempo) async {
    if (preset.tempo == newTempo) return;

    final index = widget.savedPresets.indexWhere((p) => p.id == preset.id);
    if (index != -1) {
      final updated = widget.savedPresets[index].copyWith(tempo: newTempo);
      widget.savedPresets[index] = updated;
      if (mounted) {
        if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() {});
          });
        } else {
          setState(() {});
        }
      }
      await _storageService.savePresets(widget.savedPresets);
      widget.onUpdateTempo?.call(preset.id, newTempo);
    } else {
      await _storageService.updatePresetTempo(preset.id, newTempo);
      widget.onUpdateTempo?.call(preset.id, newTempo);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    bool hasSelection = _selectedIds.isNotEmpty;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8.0),
          color: hasSelection ? Colors.blue.withValues(alpha: 0.15) : Colors.transparent,
          child: hasSelection
              ? Row(
                  children: [
                    Checkbox(
                      value: _selectedIds.length == _filteredPresets.length && _filteredPresets.isNotEmpty,
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedIds.addAll(_filteredPresets.map((e) => e.id));
                          } else {
                            _selectedIds.clear();
                          }
                        });
                      },
                    ),
                    Text("${_selectedIds.length} Selected",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.file_upload, color: Colors.blueAccent),
                      tooltip: "Export Selected",
                      onPressed: () {
                        final toExport = _sortedPresets
                            .where((p) => _selectedIds.contains(p.id))
                            .toList();
                        widget.onExportPresets(toExport);
                        _clearSelection();
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.redAccent),
                      tooltip: "Delete Selected",
                      onPressed: () => _confirmDelete(_selectedIds.toList()),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Saved Licks (${widget.savedPresets.length})",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Row(
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: widget.savedPresets.isEmpty
                              ? () => _explainDisabledPresetAction('Save or import a preset first to export.')
                              : null,
                          child: OutlinedButton.icon(
                            key: const Key('saved_presets_export_all_button'),
                            icon: const Icon(Icons.file_upload, size: 16),
                            label: const Text("Export All"),
                            onPressed: widget.savedPresets.isNotEmpty
                                ? () => widget.onExportPresets(_sortedPresets)
                                : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.file_download, size: 16),
                          label: const Text("Import"),
                          onPressed: widget.onImport,
                        ),
                      ],
                    )
                  ],
                ),
        ),
        if (!hasSelection && (widget.savedPresets.isNotEmpty || _searchQuery.isNotEmpty))
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: TextField(
              key: const Key('saved_presets_search_field'),
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search by name...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          color: Colors.black12,
          child: Row(
            children: [
              const Icon(Icons.sort, size: 18, color: Colors.white70),
              const SizedBox(width: 8),
              const Text("Sort by:", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(width: 8),
              DropdownButton<String>(
                key: const Key('sort_presets_dropdown'),
                value: _sortBy,
                dropdownColor: Colors.grey.shade900,
                underline: Container(height: 1, color: Colors.white24),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.white70),
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                items: const [
                  DropdownMenuItem(
                    value: 'Creation Date',
                    child: Text('Creation Date'),
                  ),
                  DropdownMenuItem(
                    value: 'Name',
                    child: Text('Name'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _sortBy = val;
                    });
                    widget.onSortChanged?.call(_sortBy, _isAscending);
                  }
                },
              ),
              const Spacer(),
              IconButton(
                key: const Key('sort_order_toggle_button'),
                icon: Icon(_isAscending ? Icons.arrow_upward : Icons.arrow_downward, size: 18, color: Colors.white70),
                tooltip: _isAscending ? 'Ascending' : 'Descending',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                onPressed: () {
                  setState(() {
                    _isAscending = !_isAscending;
                  });
                  widget.onSortChanged?.call(_sortBy, _isAscending);
                },
              ),
            ],
          ),
        ),
        if (!hasSelection && widget.savedPresets.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 16.0),
            color: Colors.black26,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  key: const Key('saved_presets_prev_button'),
                  icon: const Icon(Icons.skip_previous, size: 28),
                  tooltip: _filteredPresets.length >= 2
                      ? 'Previous Preset'
                      : 'Need at least 2 visible presets to cycle',
                  onPressed: _filteredPresets.length >= 2 ? _handlePrev : null,
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  key: const Key('saved_presets_play_preview_button'),
                  icon: Icon(widget.isPreviewPlaying ? Icons.stop : Icons.play_arrow),
                  label: Text(widget.isPreviewPlaying ? "Stop Preview" : "Play Preview"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.isPreviewPlaying ? Colors.redAccent : Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  onPressed: (widget.isPreviewPlaying || _filteredPresets.isNotEmpty)
                      ? _handlePlayStop
                      : null,
                ),
                const SizedBox(width: 16),
                IconButton(
                  key: const Key('saved_presets_next_button'),
                  icon: const Icon(Icons.skip_next, size: 28),
                  tooltip: _filteredPresets.length >= 2
                      ? 'Next Preset'
                      : 'Need at least 2 visible presets to cycle',
                  onPressed: _filteredPresets.length >= 2 ? _handleNext : null,
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    Icons.repeat,
                    size: 24,
                    color: widget.isPreviewLooping ? Colors.amberAccent : Colors.white38,
                  ),
                  tooltip: 'Toggle Loop',
                  onPressed: widget.onTogglePreviewLoop,
                ),
              ],
            ),
          ),
        Expanded(
          child: widget.savedPresets.isEmpty
              ? const Center(
                  child: Text(
                    "No presets saved yet.\nGenerate a lick and press the Bookmark icon!",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : _filteredPresets.isEmpty
                  ? Center(
                      child: Text(
                        'No presets match "$_searchQuery".',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey),
                      ),
                    )
                  : ReorderableListView.builder(
                  itemCount: _filteredPresets.length,
                  // onReorderItem already passes the index adjusted for the removed item.
                  onReorderItem: (oldIndex, newIndex) {
                    // Reordering while a search filter is active is disabled in the UI
                    // (the drag handle is hidden below), so this always sees the full list.
                    final sorted = _filteredPresets;
                    final moved = sorted[oldIndex];
                    final origOld = widget.savedPresets.indexWhere((p) => p.id == moved.id);
                    int origNew;
                    if (newIndex < sorted.length) {
                      origNew = widget.savedPresets.indexWhere((p) => p.id == sorted[newIndex].id);
                    } else {
                      origNew = widget.savedPresets.length - 1;
                    }
                    if (origOld != -1 && origNew != -1) {
                      widget.onReorderPresets(origOld, origNew);
                    }
                  },
                  buildDefaultDragHandles: false,
                  itemBuilder: (context, index) {
                    final preset = _filteredPresets[index];
                    _itemKeys.putIfAbsent(preset.id, () => GlobalKey());
                    
                    bool isSelected = _selectedIds.contains(preset.id);
                    bool isActive = widget.activePreviewId == preset.id;
                    bool isPlayingThis = isActive && widget.isPreviewPlaying;
                    
                    final bool hasMisalignment = _validationCache[preset.id] ?? false;
                    
                    return Card(
                      key: ValueKey(preset.id),
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: isActive ? Colors.green.withValues(alpha: 0.5) : Colors.transparent,
                          width: 1.0,
                        ),
                      ),
                      color: isSelected
                          ? Colors.blue.withValues(alpha: 0.2)
                          : (isPlayingThis ? Colors.green.withValues(alpha: 0.15) : (isActive ? Colors.green.withValues(alpha: 0.05) : Colors.grey.shade900)),
                      child: Container(
                        key: _itemKeys[preset.id],
                        child: ListTile(
                          leading: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Checkbox(
                                value: isSelected,
                                onChanged: (_) => _toggleSelection(preset.id),
                              ),
                              CircleAvatar(
                                backgroundColor: isPlayingThis ? Colors.green : (isActive ? Colors.teal : Colors.blueAccent),
                                child: Icon(isPlayingThis ? Icons.volume_up : (isActive ? Icons.play_arrow : Icons.music_note), color: Colors.white),
                              ),
                            ],
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  preset.name, 
                                  style: const TextStyle(fontWeight: FontWeight.bold), 
                                  maxLines: 3, 
                                  overflow: TextOverflow.ellipsis
                                )
                              ),
                              if (hasMisalignment) ...[
                                const SizedBox(width: 8),
                                const Tooltip(
                                  triggerMode: TooltipTriggerMode.tap,
                                  message: "The accent pattern did not match this lick's length. "
                                      "It is adjusted automatically when you play or load the preset - nothing to fix.",
                                  child: Padding(
                                    padding: EdgeInsets.all(8),
                                    child: Icon(Icons.info_outline, size: 18, color: Colors.amberAccent),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: [
                                    const Text("Tempo: ", style: TextStyle(color: Colors.white70, fontSize: 13)),
                                    InlineTempoEditor(
                                      key: ValueKey('tempo_editor_${preset.id}'),
                                      tempo: preset.tempo,
                                      onChanged: (newTempo) => _updatePresetTempo(preset, newTempo),
                                    ),
                                    const Text(" BPM | ", style: TextStyle(color: Colors.white70, fontSize: 13)),
                                    Text("System: ${preset.system}", style: const TextStyle(color: Colors.white70, fontSize: 13)),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "Generated: ${preset.createdAt.toString().split('.')[0]}",
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isPlayingThis)
                                const Padding(
                                  padding: EdgeInsets.only(right: 8.0),
                                  child: Icon(Icons.equalizer, color: Colors.greenAccent, size: 20),
                                ),
                              if (!hasSelection)
                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'load') widget.onLoadPreset(preset);
                                    if (value == 'rename') _showRenameDialog(context, preset);
                                    if (value == 'export_gp') widget.onExportGp?.call(preset);
                                    if (value == 'delete') _confirmDelete([preset.id]);
                                  },
                                  itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                                    const PopupMenuItem<String>(
                                      value: 'load',
                                      child: ListTile(
                                        leading: Icon(Icons.open_in_new, color: Colors.greenAccent),
                                        title: Text('Load Preset'),
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                    const PopupMenuItem<String>(
                                      value: 'rename',
                                      child: ListTile(
                                        leading: Icon(Icons.edit, color: Colors.amberAccent),
                                        title: Text('Rename'),
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                    if (widget.onExportGp != null)
                                      const PopupMenuItem<String>(
                                        value: 'export_gp',
                                        child: ListTile(
                                          leading: Icon(Icons.save_alt, color: Colors.lightBlueAccent),
                                          title: Text('Save as .gp'),
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                      ),
                                    const PopupMenuDivider(),
                                    const PopupMenuItem<String>(
                                      value: 'delete',
                                      child: ListTile(
                                        leading: Icon(Icons.delete, color: Colors.redAccent),
                                        title: Text('Delete'),
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ],
                                ),
                              const SizedBox(width: 8),
                              // Dragging to reorder a filtered (searched) subset is ambiguous -
                              // which full-list position did a filtered neighbour really mean? -
                              // so the handle is inert (greyed out, no listener) while searching.
                              _searchQuery.isEmpty
                                  ? ReorderableDragStartListener(
                                      index: index,
                                      child: const Tooltip(
                                        message: 'Drag to reorder',
                                        child: Padding(
                                          padding: EdgeInsets.all(8),
                                          child: Icon(Icons.drag_handle, color: Colors.white54, size: 28),
                                        ),
                                      ),
                                    )
                                  : const Tooltip(
                                      message: 'Clear the search to reorder',
                                      child: Padding(
                                        padding: EdgeInsets.all(8),
                                        child: Icon(Icons.drag_handle, color: Colors.white24, size: 28),
                                      ),
                                    ),
                            ],
                          ),
                          onTap: () {
                            if (hasSelection) {
                              _toggleSelection(preset.id);
                            } else {
                              widget.onPlayPreview(preset);
                            }
                          },
                          onLongPress: () {
                            _toggleSelection(preset.id);
                          },
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

class _RenamePresetDialog extends StatefulWidget {
  final String initialName;
  const _RenamePresetDialog({required this.initialName});

  @override
  State<_RenamePresetDialog> createState() => _RenamePresetDialogState();
}

class _RenamePresetDialogState extends State<_RenamePresetDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final String trimmed = _controller.text.trim();
    Navigator.of(context).pop(trimmed.isEmpty ? null : trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Rename Preset"),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: "Preset Name",
          border: OutlineInputBorder(),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text("Save"),
        ),
      ],
    );
  }
}

/// An inline editor for tempo with a digital keyboard input and increment/decrement arrow buttons.
class InlineTempoEditor extends StatefulWidget {
  final int tempo;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  const InlineTempoEditor({
    super.key,
    required this.tempo,
    required this.onChanged,
    this.min = 1,
    this.max = 999,
  });

  @override
  State<InlineTempoEditor> createState() => _InlineTempoEditorState();
}

class _InlineTempoEditorState extends State<InlineTempoEditor> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.tempo.toString());
    _focusNode = FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant InlineTempoEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tempo != widget.tempo && !_focusNode.hasFocus) {
      _controller.text = widget.tempo.toString();
    }
  }

  @override
  void dispose() {
    if (_focusNode.hasFocus) {
      _commitValue();
    }
    _focusNode.removeListener(_handleFocusChange);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus) {
      _commitValue();
    }
  }

  void _commitValue() {
    final int? parsed = int.tryParse(_controller.text);
    if (parsed != null && parsed > 0) {
      final clamped = parsed.clamp(widget.min, widget.max);
      _controller.text = clamped.toString();
      if (clamped != widget.tempo) {
        widget.onChanged(clamped);
      }
    } else {
      _controller.text = widget.tempo.toString();
    }
  }

  void _adjustTempo(int delta) {
    if (_focusNode.hasFocus) {
      _focusNode.removeListener(_handleFocusChange);
      _focusNode.unfocus();
      _focusNode.addListener(_handleFocusChange);
    }
    final int current = int.tryParse(_controller.text) ?? widget.tempo;
    final int next = (current + delta).clamp(widget.min, widget.max);
    _controller.text = next.toString();
    if (next != widget.tempo) {
      widget.onChanged(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Semantics(
          button: true,
          label: 'Decrease tempo',
          child: IconButton(
            key: const Key('tempo_decrement_button'),
            icon: const Icon(Icons.arrow_drop_down, size: 22, color: Colors.white70),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 28),
            splashRadius: 14,
            tooltip: 'Decrease tempo',
            onPressed: () => _adjustTempo(-1),
          ),
        ),
        SizedBox(
          width: 44,
          height: 28,
          child: TextFormField(
            key: const Key('tempo_text_field'),
            controller: _controller,
            focusNode: _focusNode,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide(color: Colors.grey.shade600, width: 0.8),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide(color: Colors.grey.shade600, width: 0.8),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: Colors.greenAccent, width: 1.2),
              ),
            ),
            onTapOutside: (_) => _focusNode.unfocus(),
            onFieldSubmitted: (_) => _focusNode.unfocus(),
          ),
        ),
        Semantics(
          button: true,
          label: 'Increase tempo',
          child: IconButton(
            key: const Key('tempo_increment_button'),
            icon: const Icon(Icons.arrow_drop_up, size: 22, color: Colors.white70),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 28),
            splashRadius: 14,
            tooltip: 'Increase tempo',
            onPressed: () => _adjustTempo(1),
          ),
        ),
      ],
    );
  }
}
