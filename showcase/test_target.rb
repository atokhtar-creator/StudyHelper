require 'xcodeproj'

# Add a UI test target only inside the temporary CI checkout.
project = Xcodeproj::Project.open('StudyHelper.xcodeproj')
app = project.targets.find { |target| target.name == 'StudyHelper' }
tests = project.new_target(:ui_test_bundle, 'ShowcaseTests', :ios, '17.0')
tests.add_dependency(app)
group = project.main_group.new_group('Showcase', 'showcase')
tests.source_build_phase.add_file_reference(group.new_file('Journey.swift'))
tests.build_configurations.each do |config|
  config.build_settings.merge!({
    'PRODUCT_NAME' => 'ShowcaseTests',
    'ONLY_ACTIVE_ARCH' => 'YES',
    'GENERATE_INFOPLIST_FILE' => 'YES',
    'PRODUCT_BUNDLE_IDENTIFIER' => 'com.atokhtar.studyhelper.showcase',
    'TEST_TARGET_NAME' => app.name,
    'TARGETED_DEVICE_FAMILY' => '1',
    'SWIFT_VERSION' => '5.0'
  })
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(app)
scheme.add_test_target(tests)
scheme.set_launch_target(app)
scheme.save_as(project.path, 'Showcase', true)

