import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'host_theme.dart';

/// Drives an OTP resend cooldown.
///
/// Counts [duration] down to zero, ticking every second. While running,
/// resending is blocked; once finished, the resend action is enabled.
/// Call [restart] after a successful resend to begin a new cooldown.
class OtpResendController extends ChangeNotifier {
  OtpResendController({this.duration = const Duration(minutes: 1)})
    : _remaining = duration;

  /// Full cooldown length. Defaults to one minute.
  final Duration duration;

  Duration _remaining;
  Timer? _timer;
  bool _started = false;

  /// Time left in the current cooldown.
  Duration get remaining => _remaining;

  /// Whether the cooldown is still counting down (resend blocked).
  bool get isRunning => _timer != null;

  /// Whether the cooldown has elapsed (resend allowed).
  bool get canResend => _started && _timer == null;

  /// Starts the cooldown if it isn't already running.
  void start() {
    if (_timer != null) return;
    _started = true;
    _remaining = duration;
    notifyListeners();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final next = _remaining - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        _remaining = Duration.zero;
        _stopTimer();
      } else {
        _remaining = next;
      }
      notifyListeners();
    });
  }

  /// Restarts the cooldown from [duration]. Use right after a resend.
  void restart() {
    _stopTimer();
    _started = false;
    _remaining = duration;
    start();
  }

  /// Stops the cooldown and marks resend as available.
  void stop() {
    _stopTimer();
    _remaining = Duration.zero;
    notifyListeners();
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }
}

/// "Resend code in 0:59" → "Resend code", with a cooldown in between.
///
/// Fully theme-adaptive out of the box (uses the ambient [TextTheme] /
/// [ColorScheme]) and fully customizable via [builder] (counting down) and
/// [resendBuilder] (ready). Provide neither for a sensible Material default.
class OtpResendTimer extends StatefulWidget {
  const OtpResendTimer({
    super.key,
    required this.onResend,
    this.controller,
    this.duration = const Duration(minutes: 1),
    this.autoStart = true,
    this.label = 'Resend code',
    this.pendingLabelBuilder,
    this.formatRemaining,
    this.style,
    this.builder,
    this.resendBuilder,
  });

  /// Called when the user requests a new code. May be async; the timer
  /// restarts automatically once it completes (unless it throws).
  final FutureOr<void> Function() onResend;

  /// Optional shared controller (e.g. to [OtpResendController.restart] from
  /// elsewhere). One is created/owned internally if omitted.
  final OtpResendController? controller;

  /// Cooldown length. Default one minute. Ignored if [controller] is given.
  final Duration duration;

  /// Start the countdown on first build.
  final bool autoStart;

  /// Text for the active resend affordance (default Material build).
  final String label;

  /// Builds the "please wait" text, given the remaining time. Defaults to
  /// `"$label in m:ss"`.
  final String Function(Duration remaining)? pendingLabelBuilder;

  /// Formats the remaining duration. Defaults to `m:ss`.
  final String Function(Duration remaining)? formatRemaining;

  /// Text style for the default builds; falls back to the theme.
  final TextStyle? style;

  /// Full custom UI while counting down.
  final Widget Function(BuildContext context, Duration remaining)? builder;

  /// Full custom UI when resend is available; call `resend` to trigger.
  final Widget Function(BuildContext context, VoidCallback resend)?
  resendBuilder;

  @override
  State<OtpResendTimer> createState() => _OtpResendTimerState();
}

class _OtpResendTimerState extends State<OtpResendTimer> {
  late final OtpResendController _controller;
  late final bool _ownsController;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ?? OtpResendController(duration: widget.duration);
    _controller.addListener(_onTick);
    if (widget.autoStart && !_controller.isRunning && !_controller.canResend) {
      _controller.start();
    }
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  String _format(Duration d) {
    if (widget.formatRemaining != null) return widget.formatRemaining!(d);
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _resend() async {
    if (_busy || !_controller.canResend) return;
    setState(() => _busy = true);
    try {
      await widget.onResend();
      _controller.restart();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = hostThemeOf(context);
    final baseStyle = widget.style ?? theme.textTheme.bodyMedium;

    if (_controller.canResend) {
      if (widget.resendBuilder != null) {
        return widget.resendBuilder!(context, _resend);
      }
      // Theme + MaterialHost: the app may use the legacy Material library.
      return Theme(
        data: theme,
        child: MaterialHost(
          child: TextButton(
            onPressed: _busy ? null : _resend,
            child: _busy
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.primary,
                    ),
                  )
                : Text(widget.label),
          ),
        ),
      );
    }

    final remaining = _controller.remaining;
    if (widget.builder != null) return widget.builder!(context, remaining);

    final text =
        widget.pendingLabelBuilder?.call(remaining) ??
        '${widget.label} in ${_format(remaining)}';
    return Text(
      text,
      style: baseStyle?.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );
  }
}
