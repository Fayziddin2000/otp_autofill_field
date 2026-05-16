import 'otp_retriever.dart';

/// Static entry points that don't need a widget in the tree.
///
/// Use these during onboarding/QA (to read the app signature your backend
/// must append to the OTP SMS) or to drive the Android phone-number picker.
abstract final class AutoOtp {
  static final OtpRetriever _retriever = OtpRetriever();

  /// `true` only on Android, where the SMS Retriever API exists. Elsewhere
  /// OTP autofill falls back to the keyboard's one-time-code suggestion.
  static bool get isSmsRetrievalSupported => OtpRetriever.isSupported;

  /// The 11-character app signature to append as the last line of the OTP
  /// SMS so Android delivers it to the app. `null` off Android.
  ///
  /// Example SMS the backend should send:
  /// ```
  /// Your code is 123456
  ///
  /// FA+9qCX9VSu
  /// ```
  static Future<String?> getAppSignature() => _retriever.getAppSignature();

  /// Shows the Android phone-number hint picker; returns the selected
  /// number or `null` if dismissed/unsupported.
  static Future<String?> requestPhoneHint() => _retriever.requestPhoneHint();
}
