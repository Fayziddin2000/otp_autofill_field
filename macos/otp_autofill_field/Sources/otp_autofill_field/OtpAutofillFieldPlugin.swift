import Cocoa
import FlutterMacOS

/// No-op macOS plugin.
///
/// `otp_autofill_field` has no native macOS implementation — the OTP field
/// is pure Flutter and the SMS Retriever is Android-only. This class exists
/// only so the `macos:` plugin entry has a real registrant
/// (`pluginClass: none` is invalid and breaks the consumer build).
public class OtpAutofillFieldPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    // Intentionally empty.
  }
}
