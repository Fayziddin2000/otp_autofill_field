import 'package:flutter/widgets.dart';

/// Controller for an [AutoOtpField].
///
/// Owns a [TextEditingController] and a [FocusNode] and tracks an error
/// state. Unlike wrapping a third-party pin controller, this is fully under
/// our control: no surprise auto-dispose, no double-dispose.
///
/// Create one to read/clear the code or flag an error from outside the
/// widget; otherwise let [AutoOtpField] manage its own.
class AutoOtpController extends ChangeNotifier {
  AutoOtpController({String? code})
      : textController = TextEditingController(text: code ?? '') {
    textController.addListener(_onTextChanged);
  }

  /// Backing text controller. Passed to the field's hidden input.
  final TextEditingController textController;

  /// Focus of the hidden input.
  final FocusNode focusNode = FocusNode();

  bool _hasError = false;
  int _shakeTick = 0;

  /// Monotonic counter; the field shakes whenever it increases.
  int get shakeTick => _shakeTick;

  /// The current code.
  String get code => textController.text;

  /// Whether the field is in the error state.
  bool get hasError => _hasError;

  void _onTextChanged() {
    // Typing clears a previous error automatically.
    if (_hasError) {
      _hasError = false;
    }
    notifyListeners();
  }

  /// Replaces the code, clamped to [maxLength] so an over-long SMS match
  /// never desyncs the fixed-length field.
  void setCode(String value, {int? maxLength}) {
    final next = (maxLength != null && value.length > maxLength)
        ? value.substring(0, maxLength)
        : value;
    if (next == textController.text) return;
    textController.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  /// Clears the code and any error state.
  void clearCode() {
    _hasError = false;
    textController.clear();
  }

  /// Puts the field into the error state and shakes it once. Auto-clears
  /// when the user types again.
  void triggerError() {
    _hasError = true;
    _shakeTick++;
    notifyListeners();
  }

  /// Clears the error state without shaking.
  void clearError() {
    if (!_hasError) return;
    _hasError = false;
    notifyListeners();
  }

  /// Moves system focus to the field (opens the keyboard).
  void requestFocus() => focusNode.requestFocus();

  @override
  void dispose() {
    textController.removeListener(_onTextChanged);
    textController.dispose();
    focusNode.dispose();
    super.dispose();
  }
}
