import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class StudioDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const StudioDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      // `value` is deprecated; `initialValue` only sets the first value, so the key
      // rebuilds the field whenever the screen changes the selection (preset load,
      // direction sync, ...).
      key: ValueKey<String>(value),
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      ),
      initialValue: value,
      items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: onChanged,
    );
  }
}

class StudioTextField extends StatelessWidget {
  final String label;
  final String hintText;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? errorText;
  final String? helperText;

  /// A comma separated list of whole numbers (rhythm, accent, note indices):
  /// opens the number keypad; space, dot and semicolon become a comma and
  /// letters are dropped (see [CommaListFormatter]).
  final bool numberList;

  /// Soft feedback shown under the field in amber ("3 is skipped"). The text
  /// is still used; this only says what the generator will ignore or change.
  final String? warningText;

  const StudioTextField({
    super.key,
    required this.label,
    required this.hintText,
    required this.controller,
    required this.onChanged,
    this.errorText,
    this.helperText,
    this.numberList = false,
    this.warningText,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: numberList ? const TextInputType.numberWithOptions(decimal: true) : null,
      inputFormatters: numberList ? const [CommaListFormatter()] : null,
      textInputAction: TextInputAction.done,
      // Keep the field AND the text under it clear of the keyboard when it scrolls into view.
      scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        errorText: errorText,
        errorMaxLines: 2,
        helperText: warningText ?? helperText,
        helperStyle: warningText != null ? const TextStyle(color: Colors.amberAccent) : null,
        helperMaxLines: 3,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      onChanged: onChanged,
    );
  }
}

class StudioNumberField extends StatefulWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const StudioNumberField({
    super.key,
    required this.label,
    required this.value,
    this.min = 0,
    this.max = 999,
    required this.onChanged,
  });

  @override
  State<StudioNumberField> createState() => _StudioNumberFieldState();
}

class _StudioNumberFieldState extends State<StudioNumberField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  /// Last value sent to the parent. Pressing Done commits twice in a row
  /// (submit, then focus loss) before the parent has rebuilt; this stops the
  /// second, identical callback.
  int? _lastSent;

  void _onFocusChange() {
    if (_focusNode.hasFocus) {
      _lastSent = null;
    } else {
      _commitValue();
    }
    if (mounted) setState(() {}); // shows / hides the "done" button
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value.toString());
    _focusNode = FocusNode();
    
    // The value is committed when the field loses focus. The iOS number pad
    // has no Done key and iOS does not unfocus on outside taps, so both are
    // provided below: a check button and onTapOutside.
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(StudioNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _lastSent = null;
    // Don't override text if the user is actively typing in it
    if (oldWidget.value != widget.value && !_focusNode.hasFocus) {
      if (_controller.text != widget.value.toString()) {
        _controller.text = widget.value.toString();
      }
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _commitValue() {
    final int? parsed = int.tryParse(_controller.text);
    if (parsed == null) {
      _controller.text = widget.value.toString(); // empty / invalid: keep the old value
      return;
    }
    final int clamped = parsed < widget.min ? widget.min : (parsed > widget.max ? widget.max : parsed);
    // Always show the value that is really used. The old code left the typed
    // text (e.g. "99") on screen whenever the clamped result equalled the old
    // value, so the field and the model disagreed.
    _controller.text = clamped.toString();
    if (clamped != widget.value && clamped != _lastSent) {
      _lastSent = clamped;
      widget.onChanged(clamped);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      focusNode: _focusNode,
      keyboardType: TextInputType.number,
      // Digits only, and no more digits than the largest allowed value has.
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(widget.max.toString().length),
      ],
      textInputAction: TextInputAction.done,
      textAlign: TextAlign.center,
      onTapOutside: (_) => _focusNode.unfocus(),
      decoration: InputDecoration(
        suffixIcon: _focusNode.hasFocus
            ? IconButton(
                tooltip: 'Done',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: const Icon(Icons.check_circle, size: 20, color: Colors.greenAccent),
                onPressed: () => _focusNode.unfocus(),
              )
            : null,
        suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        labelText: widget.label,
        labelStyle: const TextStyle(fontSize: 11, height: 1.1),
        floatingLabelAlignment: FloatingLabelAlignment.center,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        alignLabelWithHint: true,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        border: const OutlineInputBorder(),
      ),
      onFieldSubmitted: (_) => _commitValue(),
    );
  }
}

class StudioStepperField extends StatefulWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const StudioStepperField({
    super.key,
    required this.label,
    required this.value,
    this.min = 0,
    this.max = 999,
    required this.onChanged,
  });

  /// Size of one auto-repeat step while an arrow is held: about 1/30 of the
  /// range, between 1 and 5. (The old fixed x5 crossed a 1-32 range in 0.6 s.)
  static int holdStepFor(int min, int max) => ((max - min) ~/ 30).clamp(1, 5);

  @override
  State<StudioStepperField> createState() => _StudioStepperFieldState();
}

class _StudioStepperFieldState extends State<StudioStepperField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  Timer? _repeatTimer;
  Timer? _delayTimer;

  /// See the number field: stops the duplicate callback of submit + focus loss.
  int? _lastSent;

  void _onFocusChange() {
    if (_focusNode.hasFocus) {
      _lastSent = null;
    } else {
      _commitValue();
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value.toString());
    _focusNode = FocusNode();
    
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(StudioStepperField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _lastSent = null;
    if (oldWidget.value != widget.value && !_focusNode.hasFocus) {
      _controller.text = widget.value.toString();
    }
  }

  @override
  void dispose() {
    _stopHold();
    _focusNode.removeListener(_onFocusChange);
    _delayTimer?.cancel();
    _repeatTimer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _commitValue() {
    int? parsed = int.tryParse(_controller.text);
    if (parsed != null) {
      int clamped = parsed.clamp(widget.min, widget.max);
      _controller.text = clamped.toString();
      if (clamped != widget.value && clamped != _lastSent) {
        _lastSent = clamped;
        widget.onChanged(clamped);
      }
    } else {
      _controller.text = widget.value.toString();
    }
  }

  void _updateValue(int delta) {
    int current = int.tryParse(_controller.text) ?? widget.value;
    int next = (current + delta).clamp(widget.min, widget.max);
    if (next != current || current != widget.value) {
      _controller.text = next.toString();
      widget.onChanged(next);
    }
  }

  void _startHold(int delta) {
    // Drop focus from text input safely (this also commits a typed value)
    FocusManager.instance.primaryFocus?.unfocus();
    _stopHold();

    _updateValue(delta); 
    
    _delayTimer = Timer(const Duration(milliseconds: 400), () {
      _repeatTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
        if (!mounted) { _stopHold(); return; }
        _updateValue(delta * StudioStepperField.holdStepFor(widget.min, widget.max));
      });
    });
  }

  void _stopHold() {
    _delayTimer?.cancel();
    _repeatTimer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade600),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => _startHold(-1),
                onTapUp: (_) => _stopHold(),
                onTapCancel: () => _stopHold(),
                child: Semantics(
                  button: true,
                  label: 'Decrease ${widget.label}',
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.arrow_drop_down, size: 28),
                  ),
                ),
              ),
              Expanded(
                child: TextFormField(
                  controller: _controller,
                  focusNode: _focusNode,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  textAlign: TextAlign.center,
                  onTapOutside: (_) => _focusNode.unfocus(),
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 0),
                    border: InputBorder.none,
                  ),
                  onFieldSubmitted: (_) => _commitValue(),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => _startHold(1),
                onTapUp: (_) => _stopHold(),
                onTapCancel: () => _stopHold(),
                child: Semantics(
                  button: true,
                  label: 'Increase ${widget.label}',
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.arrow_drop_up, size: 28),
                  ),
                ),
              ),
            ],
          ),
          // Floating Label
          Positioned(
            top: -6,
            left: 0,
            right: 0,
            child: Align(
              alignment: Alignment.center,
              child: Container(
                color: const Color(0xFF121212), // Matches scaffold background to clip border
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade400,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CollapsibleSection extends StatelessWidget {
  final String title;
  final bool isExpanded;
  final VoidCallback onToggle;
  final Widget child;

  const CollapsibleSection({
    super.key,
    required this.title,
    required this.isExpanded,
    required this.onToggle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          trailing: Icon(isExpanded ? Icons.expand_less : Icons.expand_more, color: Colors.grey),
          onTap: onToggle,
          dense: true,
        ),
        AnimatedCrossFade(
          firstChild: Padding(padding: const EdgeInsets.only(left: 12.0, right: 12.0, bottom: 12.0), child: child),
          secondChild: const SizedBox.shrink(),
          crossFadeState: isExpanded ? CrossFadeState.showFirst : CrossFadeState.showSecond,
          duration: const Duration(milliseconds: 200),
        ),
        const Divider(height: 1, thickness: 1, color: Colors.black26),
      ],
    );
  }
}

/// Keeps only digits and turns every separator a user might type (space, dot,
/// semicolon, comma) into a single comma, so "16 16 8" becomes "16,16,8".
/// A number keypad may not offer a comma key; this makes that irrelevant.
class CommaListFormatter extends TextInputFormatter {
  const CommaListFormatter();

  /// Pure text rule, public for tests.
  static String clean(String input) {
    final StringBuffer out = StringBuffer();
    String? last;
    for (final int rune in input.runes) {
      final String ch = String.fromCharCode(rune);
      String? mapped;
      if (rune >= 0x30 && rune <= 0x39) {
        mapped = ch;
      } else if (ch == ' ' || ch == '.' || ch == ',' || ch == ';') {
        mapped = ',';
      }
      if (mapped == null) continue; // letters and symbols are dropped
      if (mapped == ',' && (last == null || last == ',')) continue; // no leading / doubled commas
      out.write(mapped);
      last = mapped;
    }
    return out.toString();
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final String text = newValue.text;
    final String cleaned = clean(text);
    int offsetFor(int position) {
      if (position < 0) return cleaned.length;
      final int p = position > text.length ? text.length : position;
      return clean(text.substring(0, p)).length;
    }

    final TextSelection sel = newValue.selection;
    return TextEditingValue(
      text: cleaned,
      selection: sel.baseOffset < 0
          ? TextSelection.collapsed(offset: cleaned.length)
          : TextSelection(baseOffset: offsetFor(sel.baseOffset), extentOffset: offsetFor(sel.extentOffset)),
    );
  }
}
