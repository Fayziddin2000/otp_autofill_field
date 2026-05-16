import 'package:flutter_web_plugins/flutter_web_plugins.dart';

/// Web registration stub.
///
/// The package needs **no** web platform code: the OTP field is pure Flutter
/// and the browser delivers the code via the standard `oneTimeCode` autofill
/// (handled by the framework, not us). This class exists only so the package
/// can *declare* web support — `registerWith` intentionally does nothing.
class OtpAutofillFieldWeb {
  static void registerWith(Registrar registrar) {
    // No-op: nothing to register on web.
  }
}
