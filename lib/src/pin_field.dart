import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auto_otp_theme.dart';

/// A dependency-free PIN/OTP cell widget.
///
/// Deliberately built around **one hidden input** behind rendered cells,
/// not one [TextField] per cell. The per-cell design (used by many older
/// pin packages) is the source of their well-known bugs: broken paste,
/// soft-keyboard backspace skipping cells, and OS autofill filling only the
/// first cell. A single field gets paste, backspace and
/// `AutofillHints.oneTimeCode` autofill correct for free.
class OtpPinField extends StatefulWidget {
  const OtpPinField({
    super.key,
    required this.length,
    required this.controller,
    required this.focusNode,
    required this.theme,
    this.hasError = false,
    this.obscureText = false,
    this.obscuringCharacter = '●',
    this.enabled = true,
    this.autoFocus = false,
    this.mainAxisAlignment = MainAxisAlignment.center,
    this.onChanged,
    this.onCompleted,
  });

  final int length;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ResolvedAutoOtpTheme theme;
  final bool hasError;
  final bool obscureText;
  final String obscuringCharacter;
  final bool enabled;
  final bool autoFocus;
  final MainAxisAlignment mainAxisAlignment;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  State<OtpPinField> createState() => _OtpPinFieldState();
}

class _OtpPinFieldState extends State<OtpPinField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    widget.focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    widget.focusNode.removeListener(_onFocusChanged);
    super.dispose();
  }

  void _onFocusChanged() => setState(() {});

  void _onChanged() {
    final value = widget.controller.text;
    setState(() {});
    widget.onChanged?.call(value);
    // No dedupe here on purpose: the owner (AutoOtpField) is the single
    // authority for "completed", so SMS autofill and typing can't be
    // suppressed by two independent guards fighting each other.
    if (value.length == widget.length) {
      widget.onCompleted?.call(value);
    }
  }

  void _handleTap() {
    if (!widget.enabled) return;
    if (!widget.focusNode.hasFocus) widget.focusNode.requestFocus();
    // Keep the (invisible) selection at the end so typing always appends.
    final text = widget.controller.text;
    widget.controller.selection =
        TextSelection.collapsed(offset: text.length);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final text = widget.controller.text;
    final focused = widget.focusNode.hasFocus;

    final cells = List<Widget>.generate(widget.length, (i) {
      final filled = i < text.length;
      final isActive = focused && i == text.length.clamp(0, widget.length - 1);
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: t.base.spacing / 2),
        child: _Cell(
          theme: t,
          width: t.base.cellWidth,
          height: t.base.cellHeight,
          isActive: isActive && widget.enabled,
          isFilled: filled,
          hasError: widget.hasError,
          child: filled
              ? Text(
                  widget.obscureText ? widget.obscuringCharacter : text[i],
                  style: t.textStyle.copyWith(
                    color: widget.hasError ? t.error : t.textStyle.color,
                  ),
                )
              : (isActive ? _BlinkingCursor(color: t.focusedBorder) : null),
        ),
      );
    });

    return Semantics(
      label: 'One-time code, ${widget.length} digits',
      textField: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              mainAxisAlignment: widget.mainAxisAlignment,
              mainAxisSize: MainAxisSize.min,
              children: cells,
            ),
            // The real input. Transparent and on top so it captures the
            // keyboard, paste menu and OS autofill, while the cells above
            // (behind in paint order) show the value.
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  enabled: widget.enabled,
                  autofocus: widget.autoFocus,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  enableInteractiveSelection: false,
                  showCursor: false,
                  // iOS QuickType + Android autofill deliver the SMS code
                  // straight into this field.
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(widget.length),
                  ],
                  style: const TextStyle(color: Colors.transparent),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.theme,
    required this.width,
    required this.height,
    required this.isActive,
    required this.isFilled,
    required this.hasError,
    this.child,
  });

  final ResolvedAutoOtpTheme theme;
  final double width;
  final double height;
  final bool isActive;
  final bool isFilled;
  final bool hasError;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final Color borderColor = hasError
        ? theme.error
        : isActive
            ? theme.focusedBorder
            : isFilled
                ? theme.filledBorder
                : theme.border;
    final double borderW =
        isActive ? theme.base.focusedBorderWidth : theme.base.borderWidth;

    BoxDecoration decoration;
    switch (theme.base.shape) {
      case AutoOtpShape.box:
        decoration = BoxDecoration(
          color: theme.fill,
          borderRadius: BorderRadius.circular(theme.base.borderRadius),
          border: Border.all(color: borderColor, width: borderW),
        );
      case AutoOtpShape.circle:
        decoration = BoxDecoration(
          color: theme.fill,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: borderW),
        );
      case AutoOtpShape.underline:
        decoration = BoxDecoration(
          color: theme.fill,
          border: Border(
            bottom: BorderSide(color: borderColor, width: borderW),
          ),
        );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: decoration,
      child: child,
    );
  }
}

class _BlinkingCursor extends StatefulWidget {
  const _BlinkingCursor({required this.color});

  final Color color;

  @override
  State<_BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<_BlinkingCursor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _c,
      child: Container(width: 2, height: 24, color: widget.color),
    );
  }
}
