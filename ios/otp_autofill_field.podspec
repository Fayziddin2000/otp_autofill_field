Pod::Spec.new do |s|
  s.name             = 'otp_autofill_field'
  s.version          = '1.0.0'
  s.summary          = 'Self-contained OTP field with SMS/keyboard autofill.'
  s.description      = <<-DESC
On iOS the OTP code is delivered by the system keyboard's one-time-code
autofill (AutofillHints.oneTimeCode), handled entirely in Dart. This plugin
registers a no-op so the package can declare iOS support; Apple does not
permit apps to read SMS programmatically.
                       DESC
  s.homepage         = 'https://github.com/fayziddin2000/otp_autofill_field'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = { 'fayziddin2000' => 'ruslanmedia.uz@gmail.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform = :ios, '12.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
