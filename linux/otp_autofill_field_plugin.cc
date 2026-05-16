#include "include/otp_autofill_field/otp_autofill_field_plugin.h"

// No-op Linux plugin.
//
// otp_autofill_field has no native Linux implementation: the OTP field is
// pure Flutter and the SMS Retriever is Android-only. This registrant exists
// only so the `linux:` plugin entry resolves (`pluginClass: none` is invalid
// and breaks the consumer build).
void otp_autofill_field_plugin_register_with_registrar(
    FlPluginRegistrar* registrar) {
  // Intentionally empty.
}
