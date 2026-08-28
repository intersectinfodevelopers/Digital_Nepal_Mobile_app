import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_theme.dart';

/// Segmented one-time-password entry: a row of single-digit boxes that
/// auto-advance as the user types and step back on delete. Reusable wherever a
/// fixed-length numeric code is entered (OTP, PIN).
///
/// Reports changes through [onChanged] and fires [onCompleted] once every cell
/// is filled. Set [hasError] to paint all cells with the danger outline and
/// [enabled] to lock input during verification.
class OtpInputField extends StatefulWidget {
  const OtpInputField({
    super.key,
    this.length = 6,
    this.onChanged,
    this.onCompleted,
    this.hasError = false,
    this.enabled = true,
    this.autoFocus = true,
  });

  final int length;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final bool hasError;
  final bool enabled;
  final bool autoFocus;

  @override
  State<OtpInputField> createState() => OtpInputFieldState();
}

class OtpInputFieldState extends State<OtpInputField> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers =
        List.generate(widget.length, (_) => TextEditingController());
    _focusNodes = List.generate(widget.length, (_) => FocusNode());
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();

  /// Clears every cell and returns focus to the first box.
  void clear() {
    for (final c in _controllers) {
      c.clear();
    }
    if (widget.autoFocus) _focusNodes.first.requestFocus();
    widget.onChanged?.call('');
    setState(() {});
  }

  void _onCellChanged(int index, String value) {
    if (value.length > 1) {
      // Handle a paste / fast multi-char input into a single cell.
      _distribute(value, startIndex: index);
      return;
    }
    if (value.isNotEmpty && index < widget.length - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    _emit();
  }

  void _distribute(String raw, {required int startIndex}) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    for (int i = 0; i < digits.length && startIndex + i < widget.length; i++) {
      _controllers[startIndex + i].text = digits[i];
    }
    final next = (startIndex + digits.length).clamp(0, widget.length - 1);
    _focusNodes[next].requestFocus();
    _emit();
  }

  void _emit() {
    final code = _code;
    widget.onChanged?.call(code);
    if (code.length == widget.length) {
      _focusNodes.last.unfocus();
      widget.onCompleted?.call(code);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int i = 0; i < widget.length; i++) ...[
          _OtpCell(
            controller: _controllers[i],
            focusNode: _focusNodes[i],
            hasError: widget.hasError,
            enabled: widget.enabled,
            autoFocus: widget.autoFocus && i == 0,
            onChanged: (v) => _onCellChanged(i, v),
            onBackspace: () {
              if (_controllers[i].text.isEmpty && i > 0) {
                _focusNodes[i - 1].requestFocus();
                _controllers[i - 1].clear();
                _emit();
              }
            },
          ),
          if (i != widget.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _OtpCell extends StatelessWidget {
  const _OtpCell({
    required this.controller,
    required this.focusNode,
    required this.hasError,
    required this.enabled,
    required this.autoFocus,
    required this.onChanged,
    required this.onBackspace,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasError;
  final bool enabled;
  final bool autoFocus;
  final ValueChanged<String> onChanged;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    final Color borderColor =
        hasError ? AppColors.danger : AppColors.border;
    final Color focusedColor =
        hasError ? AppColors.danger : AppColors.navy;

    return SizedBox(
      width: 46,
      height: 52,
      child: KeyboardListener(
        focusNode: FocusNode(skipTraversal: true),
        onKeyEvent: (event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.backspace) {
            onBackspace();
          }
        },
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          autofocus: autoFocus,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          maxLength: 1,
          showCursor: true,
          style: const TextStyle(
            color: AppColors.navy,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            counterText: '',
            contentPadding: EdgeInsets.zero,
            filled: true,
            fillColor: enabled ? AppColors.white : AppColors.background,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: focusedColor, width: 1.6),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: borderColor),
            ),
          ),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
