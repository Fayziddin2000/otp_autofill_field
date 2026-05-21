import Flutter
import UIKit

/// No-op iOS plugin.
///
/// `otp_autofill_field` has no native iOS implementation: OTP autofill on
/// iOS is delivered purely by Flutter via `AutofillHints.oneTimeCode`
/// (Apple does not permit apps to read SMS). The SMS Retriever is
/// Android-only. This class exists solely so the `ios:` plugin entry has a
/// real registrant — `pluginClass: none` is not a valid marker and breaks
/// the consumer build.
public class OtpAutofillFieldPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    // Intentionally empty.
  }
}
