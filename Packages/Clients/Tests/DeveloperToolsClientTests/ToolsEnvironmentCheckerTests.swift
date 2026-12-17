import Testing

@testable import DeveloperToolsClient

@Suite("개발 환경 검사")
struct ToolsEnvironmentCheckerTests {
  @Test(
    "선택한 Xcode에 DeviceHub나 Simulator가 있고 simctl을 사용할 수 있으면 준비가 완료된다",
    arguments: [
      ("/Applications/Xcode 27.2.app", "Contents/Applications/DeviceHub.app"),
      ("/Applications/Xcode.app", "Contents/Developer/Applications/Simulator.app"),
    ]
  )
  func selectedXcodeWithSimulatorAndSimctlIsReady(xcode: String, simulatorPath: String) {
    // Given
    let paths = [xcode, "\(xcode)/\(simulatorPath)"]

    // When
    let status = ToolsEnvironmentChecker.status(
      developerPath: "\(xcode)/Contents/Developer",
      isSimctlAvailable: true,
      fileExists: paths.contains
    )

    // Then
    #expect(status.isReady)
  }

  @Test("다른 Xcode에만 시뮬레이터가 있으면 준비가 완료되지 않는다")
  func simulatorInAnotherXcodeDoesNotSatisfyReadiness() {
    // Given
    let paths = [
      "/Applications/Xcode-beta.app",
      "/Applications/Xcode.app/Contents/Applications/DeviceHub.app",
    ]

    // When
    let status = ToolsEnvironmentChecker.status(
      developerPath: "/Applications/Xcode-beta.app/Contents/Developer",
      isSimctlAvailable: true,
      fileExists: paths.contains
    )

    // Then
    #expect(!status.isSimulatorAppAvailable)
    #expect(!status.isReady)
  }

  @Test("기본 경로에 Xcode와 DeviceHub가 있어도 simctl을 사용할 수 없으면 준비가 완료되지 않는다")
  func defaultXcodeRequiresSimctl() {
    // Given
    let xcode = "/Applications/Xcode.app"
    let paths = [xcode, "\(xcode)/Contents/Applications/DeviceHub.app"]

    // When
    let status = ToolsEnvironmentChecker.status(
      developerPath: "/Library/Developer/CommandLineTools",
      isSimctlAvailable: false,
      fileExists: paths.contains
    )

    // Then
    #expect(status.isXcodeInstalled)
    #expect(status.isSimulatorAppAvailable)
    #expect(!status.isReady)
  }
}
