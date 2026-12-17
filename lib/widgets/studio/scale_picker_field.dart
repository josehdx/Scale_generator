// [atomic:ui_honesty_stage2_of_4]
// [atomic:ui_honesty_stage1_of_4]
// [atomic:policy_exclusions_stage2]
// [atomic:stage3_scale_picker_chip_row_fix]
// [atomic:stage3_grouped_scale_picker]
import 'package:flutter/material.dart';

import '../../models/scale_catalog.dart';

/// Compact dropdown-styled selector that opens a categorized, searchable
/// scale picker bottom sheet so 48+ scales & arpeggios remain quick to navigate.
class ScalePickerField extends StatelessWidget {
  final String value;
  final List<String> availableScales;
  final ValueChanged<String?> onChanged;
  final bool enabled;
  final Set<String> disabledScales;
  final String? disabledScaleReason;

  const ScalePickerField({
    super.key,
    required this.value,
    required this.availableScales,
    required this.onChanged,
    this.enabled = true,
    this.disabledScales = const <String>{},
    this.disabledScaleReason,
  });

  Future<void> _openPicker(BuildContext context) async {
    if (!enabled) return;
    final List<ScaleCategory> grouped = ScaleCatalog.categoriesFor(availableScales);
    final String? picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C22),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _ScalePickerSheet(
        categories: grouped,
        selectedScale: value,
        disabledScales: disabledScales,
        disabledScaleReason: disabledScaleReason,
      ),
    );
    if (picked != null) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Scale: $value',
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
      child: InkWell(
        onTap: enabled ? () => _openPicker(context) : null,
        borderRadius: BorderRadius.circular(4),
        child: InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Scale',
            isDense: true,
            contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.arrow_drop_down, size: 20, color: Colors.white70),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _ScalePickerSheet extends StatefulWidget {
  final List<ScaleCategory> categories;
  final String selectedScale;
  final Set<String> disabledScales;
  final String? disabledScaleReason;

  const _ScalePickerSheet({
    required this.categories,
    required this.selectedScale,
    required this.disabledScales,
    this.disabledScaleReason,
  });

  @override
  State<_ScalePickerSheet> createState() => _ScalePickerSheetState();
}

class _ScalePickerSheetState extends State<_ScalePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _selectedCategoryId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<ScaleCategory> filtered = ScaleCatalog.filter(
      _query,
      source: widget.categories,
      categoryId: _selectedCategoryId,
    );
    final int visibleCount = filtered.fold<int>(0, (sum, c) => sum + c.scales.length);
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: FractionallySizedBox(
          heightFactor: 0.78,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                child: Row(
                  children: [
                    const Text(
                      'Select Scale',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '($visibleCount)',
                      style: const TextStyle(fontSize: 13, color: Colors.white54),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: TextField(
                  key: const Key('scale_picker_search'),
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search scale, mode, arpeggio, or alias (e.g. Byzantine)...',
                    isDense: true,
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    border: const OutlineInputBorder(),
                    contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              SizedBox(
                height: 44,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          key: const Key('scale_cat_all'),
                          label: const Text('All', style: TextStyle(fontSize: 12)),
                          selected: _selectedCategoryId == null,
                          onSelected: (_) => setState(() => _selectedCategoryId = null),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      for (final ScaleCategory cat in widget.categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            key: Key('scale_cat_${cat.id}'),
                            label: Text(cat.name, style: const TextStyle(fontSize: 12)),
                            selected: _selectedCategoryId == cat.id,
                            onSelected: (_) => setState(() {
                              _selectedCategoryId = _selectedCategoryId == cat.id ? null : cat.id;
                            }),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No matching scales found.',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 16),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final ScaleCategory cat = filtered[index];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                                child: Text(
                                  '${cat.name.toUpperCase()} (${cat.scales.length})',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.7,
                                    color: Colors.tealAccent.shade200,
                                  ),
                                ),
                              ),
                              for (final ScaleDefinition scale in cat.scales)
                                _buildScaleTile(context, scale),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScaleTile(BuildContext context, ScaleDefinition scale) {
    final bool isDisabled = widget.disabledScales.contains(scale.name);
    final bool isSelected = !isDisabled && scale.name == widget.selectedScale;
    final String detail = (isDisabled &&
            widget.disabledScaleReason != null &&
            widget.disabledScaleReason!.isNotEmpty)
        ? widget.disabledScaleReason!
        : [
            if (scale.subtitle != null && scale.subtitle!.isNotEmpty) scale.subtitle!,
            if (scale.degrees.isNotEmpty) scale.degrees,
          ].join('  •  ');

    return ListTile(
      key: Key('scale_tile_${scale.name}'),
      dense: true,
      enabled: !isDisabled,
      selected: isSelected,
      selectedTileColor: Colors.teal.shade800.withValues(alpha: 0.35),
      title: Text(
        scale.name,
        style: TextStyle(
          fontSize: 14,
          fontStyle: isDisabled ? FontStyle.italic : FontStyle.normal,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isDisabled
              ? Colors.white38
              : (isSelected ? Colors.tealAccent : Colors.white),
        ),
      ),
      subtitle: detail.isNotEmpty
          ? Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: isDisabled ? Colors.white38 : Colors.white60,
              ),
            )
          : null,
      trailing: isDisabled
          ? const Icon(Icons.block, size: 16, color: Colors.white24)
          : (isSelected
              ? const Icon(Icons.check, size: 18, color: Colors.tealAccent)
              : null),
      onTap: isDisabled ? null : () => Navigator.of(context).pop(scale.name),
    );
  }
}
