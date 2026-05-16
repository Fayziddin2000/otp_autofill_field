#include "include/otp_autofill_field/otp_autofill_field_plugin_c_api.h"

// No-op Windows plugin.
//
// otp_autofill_field has no native Windows implementation: the OTP field is
// pure Flutter and the SMS Retriever is Android-only. This registrant exists
// only so the `windows:` plugin entry resolves (`pluginClass: none` is
// invalid and breaks the consumer build).
void OtpAutofillFieldPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  // Intentionally empty.
}
