Pod::Spec.new do |s|
  s.name = 'liquid_glass_controls'
  s.version = '0.2.0-beta.2'
  s.summary = 'Native Liquid Glass controls and presentations for Flutter.'
  s.homepage = 'https://github.com/Abhishek6353/liquid_glass_controls'
  s.license = { :type => 'MIT', :file => '../LICENSE' }
  s.author = 'Liquid Glass Controls contributors'
  s.source = { :path => '.' }
  s.source_files = 'liquid_glass_controls/Sources/liquid_glass_controls/**/*.swift'
  s.resource_bundles = {'liquid_glass_controls_privacy' => ['liquid_glass_controls/Sources/liquid_glass_controls/PrivacyInfo.xcprivacy']}
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
