import FeatureCore
import Testing

@testable import MainTab

@Suite("메인 탭")
@MainActor
struct MainTabFeatureTests {
  @Test("실행이 완료되면 앱 센터에 머물고 로그 보기를 누르면 로그 탭으로 이동한다")
  func launchPreservesTabUntilLogsRequested() async {
    // Given
    let store = TestStore(initialState: MainTabFeature.State(currentTab: .appCenter)) {
      MainTabFeature().body
    }

    // When & Then
    await store.send(.child(.appCenter(.delegate(.appLaunched))))
    await store.receive(\.child.deviceLogging.appLaunched)
    await store.send(.child(.appCenter(.delegate(.showLogs)))) {
      $0.currentTab = .deviceLogging
    }
  }
}
