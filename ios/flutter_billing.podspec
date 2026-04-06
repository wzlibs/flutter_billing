Pod::Spec.new do |s|
  s.name             = 'flutter_billing'
  s.version          = '1.0.0'
  s.summary          = 'Flutter plugin for in-app purchases — App Store StoreKit 2 (iOS).'
  s.homepage         = 'https://github.com/wavez/flutter_billing'
  s.license          = { :type => 'MIT' }
  s.author           = { 'Wavez' => 'dev@wavez.io' }
  s.source           = { :path => '.' }

  s.source_files = [
    'Runner/BillingPlugin.swift',
    'apple_billing/Sources/AppStoreBillingLibrary/**/*.swift'
  ]

  s.platform     = :ios, '15.0'
  s.swift_version = '5.9'

  s.dependency 'Flutter'
  s.dependency 'Adjust', '~> 5.0'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'SWIFT_ACTIVE_COMPILATION_CONDITIONS' => '$(inherited) COCOAPODS' }
end
