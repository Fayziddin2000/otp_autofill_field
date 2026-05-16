# Changelog

## 1.1.3

* Fix: restore `ios/otp_autofill_field.podspec`. Flutter requires a podspec
  for any plugin that declares an `ios:` entry — **even with
  `pluginClass: none`** — otherwise consumer builds fail with
  "No podspec found for `otp_autofill_field`". The podspec has no source
  files (iOS is pure-Flutter autofill); `ios: pluginClass: none` is kept.

## 1.1.2

* iOS no longer ships a (no-op) native plugin — `ios: pluginClass: none`.
  OTP autofill on iOS is pure Flutter (`AutofillHints.oneTimeCode`), so no
  podspec/Swift code is needed. This removes the Swift Package Manager
  partial-score note; behavior is unchanged.

## 1.1.1

* Fix: package now correctly declares support for all 6 platforms —
  Android, iOS, web, macOS, Windows, Linux (previously only Android/iOS,
  which under-reported real support). Only Android has native code (SMS
  Retriever); everywhere else the field is pure Flutter with no native
  dependency.

## 1.1.0

* `OtpResendTimer` + `OtpResendController` — resend cooldown (default 1 min),
  theme-adaptive, customizable via `builder` / `resendBuilder`.
* Full field customization: `cellBuilder` (`OtpCellState`),
  `separatorBuilder`, cursor options, digit entry animation
  (`OtpCellAnimation`) and `haptic` feedback (`OtpHaptic`).
* Graceful degradation: every native call is guarded, so the field stays
  fully usable (manual entry, paste, completion, resend, error) when the
  SMS Retriever is unavailable — web, desktop, missing Play Services, etc.
* Cells never overflow (wrapped in `FittedBox.scaleDown`).
* Completion is detected centrally so `onCompleted` fires for typed *and*
  auto-filled codes; `onAutoFill` fires before `onCompleted`.
* Re-arms automatically on clear so a resent OTP autofills.
* Verified `flutter build web` succeeds; example gains web support.

## 1.0.0

Rebuilt as a **self-contained plugin** — no `pin_code_fields` or
`sms_autofill` dependency. Both are reimplemented.

* `AutoOtpField` — OTP field combining own PIN cells + own Android SMS
  Retriever bridge + iOS `oneTimeCode` keyboard autofill.
* `OtpPinField` — single-hidden-input PIN widget. Fixes the per-cell paste /
  soft-backspace / partial-autofill bugs of `pin_code_fields`.
* `OtpRetriever` — own Android SMS Retriever bridge (native Kotlin plugin):
  leak-free, idempotent, timeout-aware. Fixes the `sms_autofill` receiver /
  stream leak and duplicate-receiver bug.
* `AutoOtpController` — `code`, `setCode` (length-clamped), `clearCode`,
  `triggerError`, `clearError`, `requestFocus`, `hasError`. Fully owned —
  no surprise auto-dispose, no double-dispose.
* `AutoOtpTheme` / `AutoOtpShape` — null-safe styling resolved from
  `ThemeData`.
* `AutoOtp.getAppSignature()` / `requestPhoneHint()` static helpers.
* `OtpResendTimer` + `OtpResendController` — resend cooldown (default
  1 minute), theme-adaptive, fully customizable via `builder` /
  `resendBuilder`; auto-restarts after a successful resend.
* Full field customization: `cellBuilder` (draw each cell yourself,
  `OtpCellState`), `separatorBuilder` (between cells), cursor options
  (`showCursor`/`cursorColor`/`cursorWidth`/`cursorHeight`), digit entry
  animation (`cellAnimation`: none/scale/fade/slide + duration/curve), and
  `haptic` feedback (none/light/medium/heavy/selection).

Robustness:

* Cells never overflow — wrapped in `FittedBox(scaleDown)`, so a narrow
  screen, long code, big cells or wide separators shrink to fit instead of
  throwing a `RenderFlex overflowed` error.

Refill / re-verify correctness:

* SMS Retriever treated as one-shot (it is): torn down on delivery so a
  later attempt can re-arm.
* `reArmOnClear` (default true) re-arms automatically when the field is
  cleared — a **resent** OTP autofills and `onCompleted` fires again.
* Completion is driven explicitly from the autofill path, so a repeated /
  unchanged code can no longer be swallowed and `onCompleted` (your verify)
  always runs after autofill.
* `OtpRetriever.restart()` for manual re-arm.
* Completion is detected centrally from `AutoOtpController` (notifies on
  every change — typed, OS keyboard autofill, or SMS), so `onCompleted`
  can't be missed by a child widget's private listener.
* `onAutoFill` fires before `onCompleted` (informational first); the SMS
  path also guarantees `onCompleted` even if the field already held the
  code.

Behavioral guarantees:

* SMS listener and native receiver are always torn down.
* `start()` is idempotent — no duplicate native receivers.
* SMS Retriever timeout (~5 min) surfaced via `onTimeout`.
* Retriever armed only on Android; iOS uses keyboard autofill.
* Caller-supplied controller is never double-disposed.
* `onCompleted` fires exactly once per code.
