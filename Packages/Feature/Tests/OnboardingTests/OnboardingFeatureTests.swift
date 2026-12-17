import DeveloperToolsClient
import FeatureCore
import Testing

@testable import Onboarding

@Suite("온보딩")
@MainActor
struct OnboardingFeatureTests {
  @Test("온보딩이 나타나면 개발 환경을 검사하고 준비 완료를 알린다")
  func appearingChecksEnvironmentAndReportsReadiness() async {
    // Given
    let status = makeReadyStatus()

    let store = TestStore(initialState: .init()) {
      OnboardingFeature().body
    } withDependencies: {
      $0[DeveloperToolsClient.self].checkEnvironment = { status }
    }

    // When & Then
    await store.send(.view(.onAppear)) {
      $0.isChecking = true
    }

    await store.receive(\.local.environmentStatusLoaded, status) {
      $0.environmentStatus = status
      $0.isChecking = false
    }
    await store.receive(\.delegate.environmentReadinessChanged, true)
  }

  @Test("iOS 플랫폼을 설치하면 진행 로그를 표시하고 완료 후 개발 환경을 다시 검사한다")
  func installingPlatformStreamsLogsAndRechecksEnvironment() async {
    // Given
    let readyStatus = makeReadyStatus()
    let state = makeStateRequiringInstallation()

    let store = TestStore(initialState: state) {
      OnboardingFeature().body
    } withDependencies: {
      $0[DeveloperToolsClient.self].checkEnvironment = { readyStatus }
      $0[DeveloperToolsClient.self].installIOSPlatform = {
        AsyncThrowingStream { continuation in
          continuation.yield("[stdout] downloading")
          continuation.yield("[stderr] validating")
          continuation.finish()
        }
      }
    }

    // When & Then
    await store.send(.view(.installTapped)) {
      $0.isInstalling = true
      $0.installErrorMessage = nil
      $0.installLogs = []
    }

    await store.receive(\.local.installLogReceived, "[stdout] downloading") {
      $0.installLogs = ["[stdout] downloading"]
    }

    await store.receive(\.local.installLogReceived, "[stderr] validating") {
      $0.installLogs = ["[stdout] downloading", "[stderr] validating"]
    }

    await store.receive(\.local.installSucceeded) {
      $0.isInstalling = false
      $0.installErrorMessage = nil
      $0.installLogs = ["[stdout] downloading", "[stderr] validating", "[완료] iOS 플랫폼 설치가 완료되었습니다."]
    }

    await store.receive(\.view.recheckTapped) {
      $0.isChecking = true
    }

    await store.receive(\.local.environmentStatusLoaded, readyStatus) {
      $0.environmentStatus = readyStatus
      $0.isChecking = false
    }
    await store.receive(\.delegate.environmentReadinessChanged, true)
  }

  @Test("설치에 실패하면 오류를 기록하고 개발 환경이 준비되지 않았음을 알린다")
  func failedInstallationShowsErrorAndReportsUnreadyEnvironment() async {
    // Given
    let state = makeStateRequiringInstallation()

    let store = TestStore(initialState: state) {
      OnboardingFeature().body
    } withDependencies: {
      $0[DeveloperToolsClient.self].installIOSPlatform = {
        AsyncThrowingStream { continuation in
          continuation.finish(
            throwing: DeveloperToolsError.nonZeroExit(code: 1, description: "download failed")
          )
        }
      }
    }

    // When & Then
    await store.send(.view(.installTapped)) {
      $0.isInstalling = true
      $0.installErrorMessage = nil
      $0.installLogs = []
    }

    await store.receive(\.local.installFailed, "설치 명령이 실패했습니다. 종료 코드: 1, download failed") {
      $0.isInstalling = false
      $0.installErrorMessage = "설치 명령이 실패했습니다. 종료 코드: 1, download failed"
      $0.installLogs = ["[오류] 설치 명령이 실패했습니다. 종료 코드: 1, download failed"]
    }
    await store.receive(\.delegate.environmentReadinessChanged, false)
  }
}

private extension OnboardingFeatureTests {
  func makeReadyStatus() -> DeveloperToolsClient.EnvironmentStatus {
    DeveloperToolsClient.EnvironmentStatus(
      isXcodeInstalled: true,
      isSimulatorAppAvailable: true,
      isSimctlAvailable: true
    )
  }

  func makeStateRequiringInstallation() -> OnboardingFeature.State {
    var state = OnboardingFeature.State()
    state.environmentStatus = .init(
      isXcodeInstalled: true,
      isSimulatorAppAvailable: false,
      isSimctlAvailable: false
    )
    return state
  }
}
