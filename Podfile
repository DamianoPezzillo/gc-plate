# Uncomment this line to define a global platform for your project
platform :ios, '13.0'
source 'https://cocoapods-cdn.netlify.app/'
# Uncomment this line if you're using Swift
use_frameworks!
project 'My_gc-plate.xcodeproj'

target 'My_gc-plate' do
    pod 'Alamofire', '~> 5.2'
end

post_install do |installer|
	installer.pods_project.targets.each do |target|
		# Make it build with Xcode 14
		if target.respond_to?(:product_type) and target.product_type == "com.apple.product-type.bundle"
			target.build_configurations.each do |config|
				config.build_settings['CODE_SIGNING_ALLOWED'] = 'NO'
			end
		end
		# Make it work with GoogleDataTransport
		if target.name.start_with? "GoogleDataTransport"
			target.build_configurations.each do |config|
				config.build_settings['CLANG_WARN_STRICT_PROTOTYPES'] = 'NO'
			end
		end
	end
	installer.generated_projects.each do |project|
		project.targets.each do |target|
			target.build_configurations.each do |config|
				config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'
			end
		end
	end
end

