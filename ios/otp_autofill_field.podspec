#
# otp_autofill_field — iOS has NO native code.
#
# Flutter still requires a podspec for any plugin that declares an `ios:`
# platform entry, even with `pluginClass: none`. Without this file the
# consumer build fails with:
#   [!] No podspec found for `otp_autofill_field` in
#       .symlinks/plugins/otp_autofill_field/ios
# It intentionally has no source files: OTP autofill on iOS is pure Flutter
# (AutofillHints.oneTimeCode).
#
Pod::Spec.new do |s|
  s.name             = 'otp_autofill_field'
  s.version          = '1.1.3'
  s.summary          = 'Self-contained OTP input (no native iOS code).'
  s.description      = <<-DESC
iOS has no native implementation. OTP autofill is handled purely in Flutter
via AutofillHints.oneTimeCode. This podspec is present only for Flutter
CocoaPods integration.
                       DESC
  s.homepage         = 'https://github.com/Fayziddin2000/otp_autofill_field'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Fayziddin2000' => 'fayzboriyev@gmail.com' }
  s.source           = { :path => '.' }
  s.dependency 'Flutter'
  s.platform         = :ios, '12.0'
  s.swift_version    = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
