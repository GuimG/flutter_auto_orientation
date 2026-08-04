#
# CocoaPods fallback. The canonical build path is Swift Package Manager
# (see `flutter_auto_orientation/Package.swift`); this podspec exists so the
# plugin still builds in apps that have not migrated off CocoaPods yet.
#
Pod::Spec.new do |s|
  s.name             = 'flutter_auto_orientation'
  s.version          = '1.0.0'
  s.summary          = 'Force the device to rotate to a given orientation.'
  s.description      = <<-DESC
Issues an unconditional interface orientation request, which Flutter's own
SystemChrome.setPreferredOrientations skips when the requested mask is
unchanged.
                       DESC
  s.homepage         = 'https://github.com/GuimG/flutter_auto_orientation'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Guim Gonzalez' => 'guim.gonzalez@gmail.com' }
  s.source           = { :path => '.' }

  # Points into the Swift package so there is exactly one copy of the sources.
  s.source_files     = 'flutter_auto_orientation/Sources/flutter_auto_orientation/**/*.swift'

  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
end
