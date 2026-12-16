// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "Platform",
  platforms: [
    .macOS(.v15),
  ],
  products: [
    .singleTargetLibrary("ClientCore"),
    .singleTargetLibrary("DesignSystem"),
    .singleTargetLibrary("FeatureCore"),
  ],
  dependencies: [
    .package(url: "https://github.com/pointfreeco/swift-composable-architecture", exact: "1.27.0"),
  ],
  targets: [
    .target(
      name: "ClientCore",
      dependencies: [
        "Entities",
        .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
      ]
    ),
    .target(
      name: "DesignSystem"
    ),
    .target(
      name: "Entities"
    ),
    .target(
      name: "FeatureCore",
      dependencies: [
        "DesignSystem",
        "Entities",
        "Toast",
        .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
      ]
    ),
    .target(
      name: "Toast",
      dependencies: [
        "ClientCore",
        "DesignSystem",
      ]
    ),
  ]
)

extension Product {
  static func singleTargetLibrary(_ name: String) -> PackageDescription.Product {
    library(name: name, targets: [name])
  }
}
