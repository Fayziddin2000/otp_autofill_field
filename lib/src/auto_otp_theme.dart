import 'package:material_ui/material_ui.dart';

/// Cell shape for [AutoOtpField] (ignored when a custom `cellBuilder` is set).
enum AutoOtpShape {
  /// Rounded rectangle with a border on all sides.
  box,

  /// Only a bottom border.
  underline,

  /// Circular cell.
  circle,
}

/// How a digit appears in its cell.
enum OtpCellAnimation {
  /// Appears instantly.
  none,

  /// Scales up.
  scale,

  /// Fades in.
  fade,

  /// Slides up into place.
  slide,
}

/// Haptic feedback fired when a digit is entered / the code completes.
enum OtpHaptic { none, light, medium, heavy, selection }

/// Styling for an [AutoOtpField].
///
/// Null-safe by design: any color left null is resolved from the ambient
/// [ThemeData] in [resolve], so the field is legible in light and dark mode
/// with zero configuration. Everything here is ignored if you supply a
/// custom `cellBuilder` to [AutoOtpField] — then you draw the cell yourself.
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
    // Cursor
    this.showCursor = true,
    this.cursorColor,
    this.cursorWidth = 2,
    this.cursorHeight = 24,
    // Animation
    this.cellAnimation = OtpCellAnimation.scale,
    this.animationDuration = const Duration(milliseconds: 150),
    this.animationCurve = Curves.easeOut,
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

  /// Whether the blinking cursor is shown in the active empty cell.
  final bool showCursor;

  /// Cursor color. Defaults to [focusedBorderColor].
  final Color? cursorColor;
  final double cursorWidth;
  final double cursorHeight;

  /// How a digit animates into its cell.
  final OtpCellAnimation cellAnimation;
  final Duration animationDuration;
  final Curve animationCurve;

  ResolvedAutoOtpTheme resolve(ThemeData theme) {
    final scheme = theme.colorScheme;
    final focused = focusedBorderColor ?? scheme.primary;
    return ResolvedAutoOtpTheme(
      base: this,
      fill: fillColor ?? scheme.surface,
      border: borderColor ?? scheme.outlineVariant,
      focusedBorder: focused,
      filledBorder: filledBorderColor ?? scheme.primary,
      error: errorColor ?? scheme.error,
      cursor: cursorColor ?? focused,
      textStyle:
          textStyle ??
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
    required this.cursor,
    required this.textStyle,
  });

  final AutoOtpTheme base;
  final Color fill;
  final Color border;
  final Color focusedBorder;
  final Color filledBorder;
  final Color error;
  final Color cursor;
  final TextStyle textStyle;
}

/// State of a single cell, passed to a custom `cellBuilder`.
@immutable
class OtpCellState {
  const OtpCellState({
    required this.index,
    required this.character,
    required this.isActive,
    required this.isFilled,
    required this.hasError,
    required this.theme,
  });

  /// Cell position (0-based).
  final int index;

  /// The digit in this cell, or empty string if none.
  final String character;

  /// Whether this is the cell the next digit goes into (and field focused).
  final bool isActive;

  /// Whether this cell already holds a digit.
  final bool isFilled;

  /// Whether the field is in the error state.
  final bool hasError;

  /// Colors/sizes resolved against the ambient theme.
  final ResolvedAutoOtpTheme theme;
}

/// Builds one cell. Return any widget — you fully control its look.
typedef OtpCellBuilder =
    Widget Function(BuildContext context, OtpCellState state);

/// Builds the separator shown *before* cell [index] (1.. length-1).
typedef OtpSeparatorBuilder = Widget Function(BuildContext context, int index);
