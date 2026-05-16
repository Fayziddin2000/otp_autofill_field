import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Own, dependency-free wrapper around the Android **SMS Retriever API**.
///
/// Talks to this package's native plugin via a [MethodChannel] (control) and
/// an [EventChannel] (incoming SMS / native timeout). It is:
///
/// * **Leak-free** — [stop]/[dispose] always cancel the Dart subscription
///   *and* tell the native side to unregister its broadcast receiver.
/// * **Idempotent** — a second [start] while already listening is a no-op, so
///   no duplicate native receivers can pile up.
/// * **Timeout-aware** — the Android SMS Retriever dies after ~5 min with no
///   signal; both the native timeout event and an independent Dart [Timer]
///   surface it via `onTimeout`.
///
/// On platforms without an SMS Retriever (everything except Android) [start]
/// returns immediately; iOS OTP autofill is handled by the field's
/// `oneTimeCode` autofill hint, not by this retriever.
class OtpRetriever {
  OtpRetriever({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  })  : _methods = methodChannel ?? const MethodChannel(_methodChannelName),
        _events = eventChannel ?? const EventChannel(_eventChannelName);

  static const _methodChannelName = 'otp_autofill_field/methods';
  static const _eventChannelName = 'otp_autofill_field/events';

  final MethodChannel _methods;
  final EventChannel _events;

  StreamSubscription<dynamic>? _subscription;
  Timer? _timeoutTimer;
  bool _listening = false;
  bool _disposed = false;

  /// Whether an SMS listener is currently armed.
  bool get isListening => _listening;

  /// `true` only on Android, where the SMS Retriever API exists.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// The 11-character app signature the backend must append to the OTP SMS
  /// so Android delivers it. `null` off Android.
  Future<String?> getAppSignature() async {
    if (!isSupported) return null;
    try {
      return await _methods.invokeMethod<String>('getAppSignature');
    } catch (_) {
      // Plugin missing / Play Services unavailable — degrade silently.
      return null;
    }
  }

  /// Shows the Android phone-number hint picker; returns the chosen number,
  /// or `null` if dismissed/unsupported/unavailable.
  Future<String?> requestPhoneHint() async {
    if (!isSupported) return null;
    try {
      return await _methods.invokeMethod<String>('requestPhoneHint');
    } catch (_) {
      return null;
    }
  }

  /// Arms the SMS Retriever.
  ///
  /// [codeRegExp] extracts the code from the received SMS body. [onCode]
  /// fires with the extracted code. [onTimeout] fires if [timeout] elapses
  /// (or the native retriever times out) with no matching SMS; the retriever
  /// is stopped first so the callback can safely re-[start] it.
  Future<void> start({
    required RegExp codeRegExp,
    required ValueChanged<String> onCode,
    Duration? timeout,
    VoidCallback? onTimeout,
  }) async {
    if (_disposed || _listening || !isSupported) return;
    _listening = true;

    void fireTimeout() {
      // ignore: discarded_futures
      stop();
      if (!_disposed) onTimeout?.call();
    }

    try {
      _subscription = _events.receiveBroadcastStream().listen(
        (event) {
          final map = (event as Map?)?.cast<String, dynamic>() ?? const {};
          switch (map['type']) {
            case 'sms':
              final body = (map['message'] as String?) ?? '';
              final match = codeRegExp.firstMatch(body);
              final code = match?.group(0);
              if (code != null && code.isNotEmpty) {
                // The Android SMS Retriever is one-shot: it auto-expires
                // after one message. Tear down so the listener state is
                // accurate and a later [start] (e.g. resend) can re-arm.
                // ignore: discarded_futures
                stop();
                onCode(code);
              }
            case 'timeout':
              fireTimeout();
          }
        },
        onError: (_) {
          // A platform error tearing the stream down is, for our purposes,
          // equivalent to "no code arrived".
          fireTimeout();
        },
      );

      await _methods.invokeMethod('startListening');

      if (timeout != null) {
        _timeoutTimer = Timer(timeout, fireTimeout);
      }
    } catch (_) {
      // SMS Retriever could not start (plugin missing, Google Play
      // Services unavailable, OEM restriction, …). Degrade gracefully:
      // the field stays fully usable for manual entry and OS keyboard
      // autofill — only the automatic SMS read is lost. Silent on purpose:
      // onTimeout means "waited, no SMS", not "feature unavailable".
      // ignore: discarded_futures
      stop();
    }
  }

  /// Cancels the Dart subscription and tells native to unregister.
  /// Safe to call when not listening.
  Future<void> stop() async {
    _timeoutTimer?.cancel();
    _timeoutTimer = null;
    await _subscription?.cancel();
    _subscription = null;
    if (!_listening) return;
    _listening = false;
    if (!isSupported) return;
    try {
      await _methods.invokeMethod('stopListening');
    } catch (_) {
      // Native already torn down (e.g. by the OS). Desired state holds.
    }
  }

  /// Stops (if needed) and arms again — use for a resent OTP.
  Future<void> restart({
    required RegExp codeRegExp,
    required ValueChanged<String> onCode,
    Duration? timeout,
    VoidCallback? onTimeout,
  }) async {
    await stop();
    await start(
      codeRegExp: codeRegExp,
      onCode: onCode,
      timeout: timeout,
      onTimeout: onTimeout,
    );
  }

  /// Permanently releases resources. The instance must not be reused.
  Future<void> dispose() async {
    if (_disposed) return;
    await stop();
    _disposed = true;
  }
}
