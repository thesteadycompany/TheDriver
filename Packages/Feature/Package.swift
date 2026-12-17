// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "Feature",
  platforms: [
    .macOS(.v15),
  ],
  products: [
    .singleTargetLibrary("AppCenter"),
    .singleTargetLibrary("DeviceList"),
    .singleTargetLibrary("DeviceLogging"),
    .singleTargetLibrary("Onboarding"),
  ],
  dependencies: [
    .package(path: "../Clients"),
    .package(path: "../Platform"),
  ],
  targets: [
    .target(
      name: "AndroidDevicePicker",
      dependencies: [
        .product(name: "EmulatorClient", package: "Clients"),
        .product(name: "FeatureCore", package: "Platform"),
      ]
    ),
    .target(
      name: "AppCenter",
      dependencies: [
        "AndroidDevicePicker",
        "DevicePicker",
        .product(name: "AppBundleClient", package: "Clients"),
        .product(name: "AppLibraryClient", package: "Clients"),
        .product(name: "EmulatorClient", package: "Clients"),
        .product(name: "FeatureCore", package: "Platform"),
        .product(name: "SimulatorClient", package: "Clients"),
      ]
    ),
    .target(
      name: "DeviceList",
      dependencies: [
        .product(name: "EmulatorClient", package: "Clients"),
        .product(name: "FeatureCore", package: "Platform"),
        .product(name: "SimulatorClient", package: "Clients"),
      ]
    ),
    .target(
      name: "DeviceLogging",
      dependencies: [
        .product(name: "EmulatorClient", package: "Clients"),
        .product(name: "FeatureCore", package: "Platform"),
        .product(name: "SimulatorClient", package: "Clients"),
      ]
    ),
    .target(
      name: "DevicePicker",
      dependencies: [
        .product(name: "FeatureCore", package: "Platform"),
        .product(name: "SimulatorClient", package: "Clients"),
      ]
    ),
    .target(
      name: "Onboarding",
      dependencies: [
        .product(name: "DeveloperToolsClient", package: "Clients"),
        .product(name: "FeatureCore", package: "Platform"),
      ]
    ),
    .testTarget(
      name: "AndroidDevicePickerTests",
      dependencies: [
        "AndroidDevicePicker",
        .product(name: "FeatureCore", package: "Platform"),
      ]
    ),
    .testTarget(
      name: "AppCenterTests",
      dependencies: [
        "AppCenter",
        .product(name: "AppBundleClient", package: "Clients"),
        .product(name: "AppLibraryClient", package: "Clients"),
        .product(name: "EmulatorClient", package: "Clients"),
        .product(name: "FeatureCore", package: "Platform"),
        .product(name: "SimulatorClient", package: "Clients"),
      ]
    ),
    .testTarget(
      name: "DeviceListTests",
      dependencies: [
        "DeviceList",
        .product(name: "EmulatorClient", package: "Clients"),
        .product(name: "FeatureCore", package: "Platform"),
        .product(name: "SimulatorClient", package: "Clients"),
      ]
    ),
    .testTarget(
      name: "DeviceLoggingTests",
      dependencies: [
        "DeviceLogging",
        .product(name: "EmulatorClient", package: "Clients"),
        .product(name: "FeatureCore", package: "Platform"),
        .product(name: "SimulatorClient", package: "Clients"),
      ]
    ),
    .testTarget(
      name: "DevicePickerTests",
      dependencies: [
        "DevicePicker",
        .product(name: "FeatureCore", package: "Platform"),
      ]
    ),
    .testTarget(
      name: "OnboardingTests",
      dependencies: [
        "Onboarding",
        .product(name: "DeveloperToolsClient", package: "Clients"),
        .product(name: "FeatureCore", package: "Platform"),
      ]
    ),
  ]
)

extension Product {
  static func singleTargetLibrary(_ name: String) -> PackageDescription.Product {
    library(name: name, targets: [name])
  }
}
