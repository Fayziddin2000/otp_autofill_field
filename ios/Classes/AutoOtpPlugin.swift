import Flutter
import UIKit

/// iOS side of `auto_otp`.
///
/// Intentionally a no-op. iOS does not allow apps to read SMS, so OTP
/// autofill is delivered by the system keyboard's one-time-code suggestion,
/// which the Flutter field requests via `AutofillHints.oneTimeCode` inside an
/// `AutofillGroup`. No method/event channel is needed here; this class only
/// exists so the package can declare iOS plugin support.
public class AutoOtpPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    // Nothing to register: the iOS OTP path is pure Flutter autofill.
  }
}
