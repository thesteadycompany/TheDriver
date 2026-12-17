import XCTest

@testable import DeveloperToolsClient

final class ToolsEnvironmentCheckerTests: XCTestCase {
  func testDeviceHubInSelectedXcodeIsSufficient() {
    let xcode = "/Applications/Xcode 27.2.app"
    let paths = [xcode, "\(xcode)/Contents/Applications/DeviceHub.app"]
    let status = ToolsEnvironmentChecker.status(
      developerPath: "\(xcode)/Contents/Developer",
      isSimctlAvailable: true,
      fileExists: paths.contains
    )

    XCTAssertTrue(status.isReady)
  }

  func testLegacySimulatorIsStillRecognized() {
    let xcode = "/Applications/Xcode.app"
    let paths = [xcode, "\(xcode)/Contents/Developer/Applications/Simulator.app"]
    let status = ToolsEnvironmentChecker.status(
      developerPath: "\(xcode)/Contents/Developer",
      isSimctlAvailable: true,
      fileExists: paths.contains
    )

    XCTAssertTrue(status.isReady)
  }

  func testSimulatorAppMustBelongToSelectedXcode() {
    let paths = [
      "/Applications/Xcode-beta.app",
      "/Applications/Xcode.app/Contents/Applications/DeviceHub.app",
    ]
    let status = ToolsEnvironmentChecker.status(
      developerPath: "/Applications/Xcode-beta.app/Contents/Developer",
      isSimctlAvailable: true,
      fileExists: paths.contains
    )

    XCTAssertFalse(status.isSimulatorAppAvailable)
    XCTAssertFalse(status.isReady)
  }

  func testDefaultXcodeDoesNotBypassMissingSimctl() {
    let xcode = "/Applications/Xcode.app"
    let paths = [xcode, "\(xcode)/Contents/Applications/DeviceHub.app"]
    let status = ToolsEnvironmentChecker.status(
      developerPath: "/Library/Developer/CommandLineTools",
      isSimctlAvailable: false,
      fileExists: paths.contains
    )

    XCTAssertTrue(status.isXcodeInstalled)
    XCTAssertTrue(status.isSimulatorAppAvailable)
    XCTAssertFalse(status.isReady)
  }
}
