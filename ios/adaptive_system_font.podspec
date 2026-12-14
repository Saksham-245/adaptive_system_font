#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint adaptive_system_font.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'adaptive_system_font'
  s.version          = '0.0.1'
  s.summary          = 'Makes Flutter text follow the system font.'
  s.description      = <<-DESC
Makes Flutter text follow the system font.
                       DESC
  s.homepage         = 'http://example.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'adaptive_system_font authors' => 'noreply@example.com' }
  s.source           = { :path => '.' }
  s.source_files = 'adaptive_system_font/Sources/adaptive_system_font/**/*'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'

  # If your plugin requires a privacy manifest, for example if it uses any
  # required reason APIs, update the PrivacyInfo.xcprivacy file to describe your
  # plugin's privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'adaptive_system_font_privacy' => ['adaptive_system_font/Sources/adaptive_system_font/PrivacyInfo.xcprivacy']}
end
