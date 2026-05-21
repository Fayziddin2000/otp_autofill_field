#
# otp_autofill_field — macOS has a real but empty no-op plugin class.
#
# Flutter requires a podspec for any plugin that declares a `macos:` entry.
# `pluginClass: none` is invalid (Flutter treats it as a class name), so
# macOS ships an empty FlutterPlugin. The OTP field is pure Flutter; the
# SMS Retriever is Android-only.
#
Pod::Spec.new do |s|
  s.name             = 'otp_autofill_field'
  s.version          = '1.2.0'
  s.summary          = 'Self-contained OTP input (no-op native macOS plugin).'
  s.description      = <<-DESC
macOS has no native implementation; the native class is an empty no-op.
                       DESC
  s.homepage         = 'https://github.com/Fayziddin2000/otp_autofill_field'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Fayziddin2000' => 'fayzboriyev@gmail.com' }
  s.source           = { :path => '.' }
  # Sources live under the Swift Package layout so CocoaPods and SwiftPM share
  # the same files (SwiftPM manifest: macos/otp_autofill_field/Package.swift).
  s.source_files     = 'otp_autofill_field/Sources/otp_autofill_field/**/*'
  s.dependency 'FlutterMacOS'
  s.platform         = :osx, '10.11'
  s.swift_version    = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
