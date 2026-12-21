#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint qsvalpr.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'qsvalpr'
  s.version          = '1.0.0'
  s.summary          = 'Vehicle and license plate recognition for Flutter, on device.'
  s.description      = <<-DESC
Vehicle and license plate recognition for Flutter, on Android and iOS. Built on the ALPR SDK.
                       DESC
  s.homepage         = 'https://qazsmartvision.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'QazSmartVision.AI' => 'info@qazsmartvision.com' }
  s.source           = { :path => '.' }
  s.source_files = 'qsvalpr/Sources/qsvalpr/**/*'
  s.vendored_frameworks = 'qsvalpr/Frameworks/qsvalpr.xcframework'
  s.dependency 'Flutter'
  s.platform = :ios, '16.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'

  # If your plugin requires a privacy manifest, for example if it uses any
  # required reason APIs, update the PrivacyInfo.xcprivacy file to describe your
  # plugin's privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'qsvalpr_privacy' => ['qsvalpr/Sources/qsvalpr/PrivacyInfo.xcprivacy']}
end
