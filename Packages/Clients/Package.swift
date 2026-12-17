// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "Clients",
  platforms: [
    .macOS(.v15),
  ],
  products: [
    .singleTargetLibrary("AppBundleClient"),
    .singleTargetLibrary("AppLibraryClient"),
    .singleTargetLibrary("DeveloperToolsClient"),
    .singleTargetLibrary("EmulatorClient"),
    .singleTargetLibrary("SimulatorClient"),
  ],
  dependencies: [
    .package(path: "../Platform"),
  ],
  targets: [
    .target(
      name: "AppBundleClient",
      dependencies: [
        .product(name: "ClientCore", package: "Platform")
      ]
    ),
    .target(
      name: "AppLibraryClient",
      dependencies: [
        .product(name: "ClientCore", package: "Platform")
      ]
    ),
    .target(
      name: "DeveloperToolsClient",
      dependencies: [
        .product(name: "ClientCore", package: "Platform")
      ]
    ),
    .target(
      name: "EmulatorClient",
      dependencies: [
        .product(name: "ClientCore", package: "Platform")
      ]
    ),
    .target(
      name: "SimulatorClient",
      dependencies: [
        .product(name: "ClientCore", package: "Platform")
      ]
    ),
    .testTarget(
      name: "AppBundleClientTests",
      dependencies: [
        "AppBundleClient",
      ]
    ),
    .testTarget(
      name: "AppLibraryClientTests",
      dependencies: [
        "AppLibraryClient",
      ]
    ),
    .testTarget(
      name: "DeveloperToolsClientTests",
      dependencies: [
        "DeveloperToolsClient",
      ]
    ),
    .testTarget(
      name: "EmulatorClientTests",
      dependencies: [
        "EmulatorClient",
      ]
    ),
  ]
)

extension Product {
  static func singleTargetLibrary(_ name: String) -> PackageDescription.Product {
    library(name: name, targets: [name])
  }
}
