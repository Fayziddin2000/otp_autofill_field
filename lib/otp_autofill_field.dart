/// otp_autofill_field
///
/// A self-contained OTP input. It does **not** depend on `pin_code_fields`
/// or `sms_autofill`; both are reimplemented here, better:
///
/// * **One hidden input behind the cells**, instead of one field per cell.
///   The per-cell design is why older pin packages mishandle paste, soft
///   backspace and autofill — this design gets all three right for free.
/// * **Own Android SMS Retriever bridge** with a leak-free, idempotent,
///   timeout-aware lifecycle (cancels the Dart stream *and* unregisters the
///   native receiver; a double `start()` cannot register two receivers).
/// * **iOS one-time-code autofill** via an [AutofillGroup] + the
///   `oneTimeCode` hint, so iOS surfaces the SMS code on the keyboard
///   automatically (Apple disallows reading SMS programmatically — this is
///   the supported path).
/// * **Single completion** — `onCompleted` fires exactly once per code.
/// * **Owned controller** — no surprise auto-dispose, no double-dispose.
library;

export 'src/auto_otp.dart';
export 'src/auto_otp_controller.dart';
export 'src/auto_otp_field.dart';
export 'src/auto_otp_theme.dart';
export 'src/otp_resend_timer.dart';
export 'src/otp_retriever.dart';
export 'src/pin_field.dart';
