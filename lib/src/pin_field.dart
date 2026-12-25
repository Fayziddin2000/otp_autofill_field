import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'auto_otp_theme.dart';
import 'host_theme.dart';

/// A dependency-free PIN/OTP cell widget.
///
/// Built around **one hidden input** behind rendered cells, not one
/// [TextField] per cell. The per-cell design (used by older pin packages) is
/// the source of their well-known bugs: broken paste, soft-keyboard
/// backspace skipping cells, and OS autofill filling only the first cell. A
/// single field gets paste, backspace and `oneTimeCode` autofill right.
///
/// Customization, in order of power:
/// * tweak [theme] (shape, sizes, colors, cursor, animation),
/// * insert a [separatorBuilder] between cells,
/// * replace a cell entirely with [cellBuilder] — then you draw everything.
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
    this.haptic = OtpHaptic.light,
    this.cellBuilder,
    this.separatorBuilder,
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

  /// Haptic feedback when a digit is entered. [OtpHaptic.none] disables it.
  final OtpHaptic haptic;

  /// Draw a cell yourself. When set, [theme] visuals are ignored for the
  /// cell body (you still get the resolved theme via [OtpCellState.theme]).
  final OtpCellBuilder? cellBuilder;

  /// Widget shown before each cell except the first (e.g. a dash or gap).
  final OtpSeparatorBuilder? separatorBuilder;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  State<OtpPinField> createState() => _OtpPinFieldState();
}

class _OtpPinFieldState extends State<OtpPinField> {
  int _prevLength = 0;

  @override
  void initState() {
    super.initState();
    _prevLength = widget.controller.text.length;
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

  void _fireHaptic() {
    switch (widget.haptic) {
      case OtpHaptic.none:
        break;
      case OtpHaptic.light:
        HapticFeedback.lightImpact();
      case OtpHaptic.medium:
        HapticFeedback.mediumImpact();
      case OtpHaptic.heavy:
        HapticFeedback.heavyImpact();
      case OtpHaptic.selection:
        HapticFeedback.selectionClick();
    }
  }

  void _onChanged() {
    final value = widget.controller.text;
    if (value.length > _prevLength) _fireHaptic();
    _prevLength = value.length;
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
    widget.controller.selection = TextSelection.collapsed(offset: text.length);
  }

  Widget _animate(Widget child) {
    final t = widget.theme.base;
    if (t.cellAnimation == OtpCellAnimation.none) return child;
    return AnimatedSwitcher(
      duration: t.animationDuration,
      switchInCurve: t.animationCurve,
      transitionBuilder: (c, anim) {
        switch (t.cellAnimation) {
          case OtpCellAnimation.scale:
            return ScaleTransition(scale: anim, child: c);
          case OtpCellAnimation.fade:
            return FadeTransition(opacity: anim, child: c);
          case OtpCellAnimation.slide:
            return FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.35),
                  end: Offset.zero,
                ).animate(anim),
                child: c,
              ),
            );
          case OtpCellAnimation.none:
            return c;
        }
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final text = widget.controller.text;
    final focused = widget.focusNode.hasFocus;

    final children = <Widget>[];
    for (var i = 0; i < widget.length; i++) {
      if (i > 0 && widget.separatorBuilder != null) {
        children.add(widget.separatorBuilder!(context, i));
      }

      final filled = i < text.length;
      final isActive =
          focused &&
          widget.enabled &&
          i == text.length.clamp(0, widget.length - 1);
      final char = filled
          ? (widget.obscureText ? widget.obscuringCharacter : text[i])
          : '';

      final state = OtpCellState(
        index: i,
        character: char,
        isActive: isActive,
        isFilled: filled,
        hasError: widget.hasError,
        theme: t,
      );

      Widget cell;
      if (widget.cellBuilder != null) {
        cell = widget.cellBuilder!(context, state);
      } else {
        cell = _Cell(
          state: state,
          child: filled
              ? _animate(
                  Text(
                    char,
                    key: ValueKey('c$i-$char'),
                    style: t.textStyle.copyWith(
                      color: widget.hasError ? t.error : t.textStyle.color,
                    ),
                  ),
                )
              : (isActive && t.base.showCursor
                    ? _BlinkingCursor(
                        color: t.cursor,
                        width: t.base.cursorWidth,
                        height: t.base.cursorHeight,
                      )
                    : null),
        );
        cell = Padding(
          padding: EdgeInsets.symmetric(horizontal: t.base.spacing / 2),
          child: cell,
        );
      }
      children.add(cell);
    }

    return Semantics(
      label: 'One-time code, ${widget.length} digits',
      textField: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // FittedBox guarantees the row never overflows: it shrinks to
            // fit a narrow screen / long code / big cells, and leaves the
            // layout untouched when it already fits.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: widget.mainAxisAlignment,
                mainAxisSize: MainAxisSize.min,
                children: children,
              ),
            ),
            // The real input. Transparent and on top so it captures the
            // keyboard, paste menu and OS autofill, while the cells above
            // (behind in paint order) show the value.
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                // MaterialHost: the app may use the legacy Material library.
                child: MaterialHost(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: widget.focusNode,
                    enabled: widget.enabled,
                    autofocus: widget.autoFocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    enableInteractiveSelection: false,
                    showCursor: false,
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
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.state, this.child});

  final OtpCellState state;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final t = state.theme;
    final Color borderColor = state.hasError
        ? t.error
        : state.isActive
        ? t.focusedBorder
        : state.isFilled
        ? t.filledBorder
        : t.border;
    final double borderW = state.isActive
        ? t.base.focusedBorderWidth
        : t.base.borderWidth;

    BoxDecoration decoration;
    switch (t.base.shape) {
      case AutoOtpShape.box:
        decoration = BoxDecoration(
          color: t.fill,
          borderRadius: BorderRadius.circular(t.base.borderRadius),
          border: Border.all(color: borderColor, width: borderW),
        );
      case AutoOtpShape.circle:
        decoration = BoxDecoration(
          color: t.fill,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: borderW),
        );
      case AutoOtpShape.underline:
        decoration = BoxDecoration(
          color: t.fill,
          border: Border(
            bottom: BorderSide(color: borderColor, width: borderW),
          ),
        );
    }

    return AnimatedContainer(
      duration: t.base.animationDuration,
      curve: t.base.animationCurve,
      width: t.base.cellWidth,
      height: t.base.cellHeight,
      alignment: Alignment.center,
      decoration: decoration,
      child: child,
    );
  }
}

class _BlinkingCursor extends StatefulWidget {
  const _BlinkingCursor({
    required this.color,
    required this.width,
    required this.height,
  });

  final Color color;
  final double width;
  final double height;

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
      child: Container(
        width: widget.width,
        height: widget.height,
        color: widget.color,
      ),
    );
  }
}
