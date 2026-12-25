import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'auto_otp_controller.dart';
import 'auto_otp_theme.dart';
import 'host_theme.dart';
import 'otp_retriever.dart';
import 'pin_field.dart';

/// A fixed-length OTP input that fills itself from an incoming SMS.
///
/// Self-contained: a clean PIN field ([OtpPinField]) plus this package's own
/// Android SMS Retriever bridge ([OtpRetriever]). No `pin_code_fields` or
/// `sms_autofill` dependency. On Android the SMS Retriever is armed
/// automatically; on **iOS the field carries the `oneTimeCode` autofill
/// hint inside an [AutofillGroup]**, so iOS reads the code from Messages and
/// offers it on the keyboard automatically. You only wire [onCompleted].
class AutoOtpField extends StatefulWidget {
  const AutoOtpField({
    super.key,
    this.length = 6,
    this.controller,
    this.onChanged,
    this.onCompleted,
    this.onAutoFill,
    this.onTimeout,
    this.autoStart = true,
    this.autoStopOnCompleted = true,
    this.reArmOnClear = true,
    this.autoFocus = true,
    this.listenTimeout = const Duration(minutes: 5),
    this.smsCodeRegExp,
    this.theme = const AutoOtpTheme(),
    this.obscureText = false,
    this.obscuringCharacter = '●',
    this.mainAxisAlignment = MainAxisAlignment.center,
    this.enabled = true,
    this.haptic = OtpHaptic.light,
    this.cellBuilder,
    this.separatorBuilder,
  });

  /// Number of cells / expected code length.
  final int length;

  /// Optional external controller. If omitted one is created and disposed
  /// internally; if supplied it is **never** disposed by this widget.
  final AutoOtpController? controller;

  final ValueChanged<String>? onChanged;

  /// Fires once when [length] digits are present. De-duplicated.
  final ValueChanged<String>? onCompleted;

  /// Fires when the code was injected from an SMS (not typed).
  final ValueChanged<String>? onAutoFill;

  /// Fires if [listenTimeout] (or the native retriever) elapses with no
  /// matching SMS. Android only; the retriever is already stopped.
  final VoidCallback? onTimeout;

  /// Arm the SMS Retriever on init (Android). No effect elsewhere.
  final bool autoStart;

  /// Stop listening once a full code is entered.
  final bool autoStopOnCompleted;

  /// Re-arm the SMS Retriever automatically when the code is cleared (e.g.
  /// after a failed verification), so a **resent** OTP autofills too.
  /// Needed because the Android SMS Retriever is one-shot.
  final bool reArmOnClear;

  final bool autoFocus;

  /// How long to keep the SMS Retriever armed. The OS hard-limits it to
  /// ~5 minutes; larger values are clamped by the platform.
  final Duration listenTimeout;

  /// Pattern used to pull the code out of the SMS body. Defaults to exactly
  /// [length] digits.
  final RegExp? smsCodeRegExp;

  final AutoOtpTheme theme;
  final bool obscureText;
  final String obscuringCharacter;
  final MainAxisAlignment mainAxisAlignment;
  final bool enabled;

  /// Haptic feedback on digit entry. [OtpHaptic.none] disables it.
  final OtpHaptic haptic;

  /// Draw each cell yourself (full control). See [OtpCellBuilder].
  final OtpCellBuilder? cellBuilder;

  /// Widget between cells, e.g. a dash or extra gap. See [OtpSeparatorBuilder].
  final OtpSeparatorBuilder? separatorBuilder;

  @override
  State<AutoOtpField> createState() => _AutoOtpFieldState();
}

class _AutoOtpFieldState extends State<AutoOtpField>
    with SingleTickerProviderStateMixin {
  late final AutoOtpController _controller;
  late final bool _ownsController;
  final OtpRetriever _retriever = OtpRetriever();

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  int _lastShakeTick = 0;
  String? _completedReported;

  RegExp get _codeRegExp =>
      widget.smsCodeRegExp ?? RegExp('\\d{${widget.length}}');

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AutoOtpController();
    _lastShakeTick = _controller.shakeTick;
    _lastText = _controller.code;
    _controller.addListener(_onControllerChanged);
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startListening());
    }
  }

  bool _reArming = false;
  String _lastText = '';

  void _onControllerChanged() {
    if (_controller.shakeTick != _lastShakeTick) {
      _lastShakeTick = _controller.shakeTick;
      _shake.forward(from: 0);
    }
    // Single source of truth for change/completion. AutoOtpController
    // notifies on EVERY text change — typed, OS keyboard autofill, or our
    // SMS retriever's setCode — so completion can never be missed by
    // depending on a child widget's private listener.
    final code = _controller.code;
    if (code != _lastText) {
      _lastText = code;
      _handleChanged(code);
      if (code.length == widget.length) _handleCompleted(code);
    }
    // Field was cleared (e.g. after a failed verify) → re-arm so a resent
    // OTP autofills, since the Android SMS Retriever is one-shot.
    if (widget.autoStart &&
        widget.reArmOnClear &&
        _controller.code.isEmpty &&
        !_reArming &&
        !_retriever.isListening &&
        OtpRetriever.isSupported) {
      _reArming = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _startListening();
        _reArming = false;
      });
    }
  }

  Future<void> _startListening() async {
    if (!mounted) return;
    await _retriever.start(
      codeRegExp: _codeRegExp,
      timeout: widget.listenTimeout,
      onTimeout: () {
        if (mounted) widget.onTimeout?.call();
      },
      onCode: (code) {
        if (!mounted) return;
        final clamped = code.length > widget.length
            ? code.substring(0, widget.length)
            : code;
        // onAutoFill first (informational), so a consumer can't accidentally
        // overwrite onCompleted's effect by running after it.
        widget.onAutoFill?.call(clamped);
        _controller.setCode(clamped, maxLength: widget.length);
        // Safety net: if the field already held this code (setCode is a
        // no-op → no notify), completion still fires. _handleCompleted
        // de-dupes, so this never double-reports.
        if (_controller.code.length == widget.length) {
          _handleCompleted(_controller.code);
        }
      },
    );
  }

  void _handleCompleted(String value) {
    if (value == _completedReported) return;
    _completedReported = value;
    widget.onCompleted?.call(value);
    if (widget.autoStopOnCompleted) _retriever.stop();
  }

  void _handleChanged(String value) {
    if (value.length < widget.length) _completedReported = null;
    widget.onChanged?.call(value);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _shake.dispose();
    _retriever.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resolved = widget.theme.resolve(hostThemeOf(context));
    return AutofillGroup(
      child: AnimatedBuilder(
        animation: Listenable.merge([_shake, _controller]),
        builder: (context, _) {
          // Damped horizontal oscillation.
          final dx = _shake.isAnimating
              ? math.sin(_shake.value * math.pi * 4) * 12 * (1 - _shake.value)
              : 0.0;
          return Transform.translate(
            offset: Offset(dx, 0),
            child: OtpPinField(
              length: widget.length,
              controller: _controller.textController,
              focusNode: _controller.focusNode,
              theme: resolved,
              hasError: _controller.hasError,
              obscureText: widget.obscureText,
              obscuringCharacter: widget.obscuringCharacter,
              enabled: widget.enabled,
              autoFocus: widget.autoFocus,
              mainAxisAlignment: widget.mainAxisAlignment,
              haptic: widget.haptic,
              cellBuilder: widget.cellBuilder,
              separatorBuilder: widget.separatorBuilder,
              // Callbacks are intentionally NOT forwarded here: AutoOtpField
              // drives onChanged/onCompleted centrally from the controller
              // (see _onControllerChanged) so they fire exactly once
              // regardless of how the text arrived.
            ),
          );
        },
      ),
    );
  }
}
