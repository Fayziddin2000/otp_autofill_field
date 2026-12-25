#
# otp_autofill_field — iOS has a real but empty no-op plugin class.
#
# Flutter requires a podspec for any plugin that declares an `ios:` entry.
# `pluginClass: none` is NOT a valid "no native code" marker (Flutter treats
# it as a class name), so iOS ships an empty FlutterPlugin instead. OTP
# autofill on iOS is pure Flutter (AutofillHints.oneTimeCode).
#
Pod::Spec.new do |s|
  s.name             = 'otp_autofill_field'
  s.version          = '2.0.0'
  s.summary          = 'Self-contained OTP input (no-op native iOS plugin).'
  s.description      = <<-DESC
iOS autofill is pure Flutter (AutofillHints.oneTimeCode); the native class
is an empty no-op. The SMS Retriever is Android-only.
                       DESC
  s.homepage         = 'https://github.com/Fayziddin2000/otp_autofill_field'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Fayziddin2000' => 'fayzboriyev@gmail.com' }
  s.source           = { :path => '.' }
  # Sources live under the Swift Package layout so CocoaPods and SwiftPM share
  # the same files (SwiftPM manifest: ios/otp_autofill_field/Package.swift).
  s.source_files     = 'otp_autofill_field/Sources/otp_autofill_field/**/*'
  s.dependency 'Flutter'
  s.platform         = :ios, '12.0'
  s.swift_version    = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
