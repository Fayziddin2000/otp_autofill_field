import 'package:flutter/material.dart';

/// Cell shape for [AutoOtpField].
enum AutoOtpShape {
  /// Rounded rectangle with a border on all sides.
  box,

  /// Only a bottom border.
  underline,

  /// Circular cell.
  circle,
}

/// Styling for an [AutoOtpField].
///
/// Null-safe by design: any color left null is resolved from the ambient
/// [ThemeData] in [_Resolved], so the field is legible in light and dark
/// mode with zero configuration.
@immutable
class AutoOtpTheme {
  const AutoOtpTheme({
    this.shape = AutoOtpShape.box,
    this.cellWidth = 48,
    this.cellHeight = 56,
    this.spacing = 8,
    this.borderRadius = 8,
    this.borderWidth = 1.5,
    this.focusedBorderWidth = 2,
    this.fillColor,
    this.borderColor,
    this.focusedBorderColor,
    this.filledBorderColor,
    this.errorColor,
    this.textStyle,
  });

  final AutoOtpShape shape;
  final double cellWidth;
  final double cellHeight;
  final double spacing;
  final double borderRadius;
  final double borderWidth;
  final double focusedBorderWidth;

  /// Cell background. Defaults to the theme surface.
  final Color? fillColor;

  /// Border of an empty, unfocused cell.
  final Color? borderColor;

  /// Border of the currently active cell.
  final Color? focusedBorderColor;

  /// Border of a cell that already holds a digit.
  final Color? filledBorderColor;

  /// Color for borders/text in the error state.
  final Color? errorColor;

  final TextStyle? textStyle;

  ResolvedAutoOtpTheme resolve(ThemeData theme) {
    final scheme = theme.colorScheme;
    return ResolvedAutoOtpTheme(
      base: this,
      fill: fillColor ?? scheme.surface,
      border: borderColor ?? scheme.outlineVariant,
      focusedBorder: focusedBorderColor ?? scheme.primary,
      filledBorder: filledBorderColor ?? scheme.primary,
      error: errorColor ?? scheme.error,
      textStyle: textStyle ??
          theme.textTheme.titleLarge?.copyWith(
            color: scheme.onSurface,
            fontWeight: FontWeight.w600,
          ) ??
          TextStyle(color: scheme.onSurface, fontSize: 22),
    );
  }
}

/// [AutoOtpTheme] with all colors resolved against a concrete [ThemeData].
@immutable
class ResolvedAutoOtpTheme {
  const ResolvedAutoOtpTheme({
    required this.base,
    required this.fill,
    required this.border,
    required this.focusedBorder,
    required this.filledBorder,
    required this.error,
    required this.textStyle,
  });

  final AutoOtpTheme base;
  final Color fill;
  final Color border;
  final Color focusedBorder;
  final Color filledBorder;
  final Color error;
  final TextStyle textStyle;
}
