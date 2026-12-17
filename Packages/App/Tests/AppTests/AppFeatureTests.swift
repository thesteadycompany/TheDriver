import FeatureCore
import MainTab
import Testing

@testable import App

@Suite("앱 시작과 온보딩")
@MainActor
struct AppFeatureTests {
  @Test("개발 환경이 준비될 때까지 온보딩을 표시하고 준비가 끝나면 닫는다")
  func onboardingStaysVisibleUntilEnvironmentIsReady() async {
    // Given
    let store = TestStore(initialState: .init()) {
      AppFeature().body
    }
    #expect(store.state.isOnboardingPresented)

    // When & Then
    await store.send(.child(.onboarding(.delegate(.environmentReadinessChanged(false)))))
    #expect(store.state.isOnboardingPresented)

    await store.send(.child(.onboarding(.delegate(.environmentReadinessChanged(true))))) {
      $0.isOnboardingPresented = false
    }
  }

  @Test(
    "온보딩이 표시되거나 닫혀도 선택한 탭과 각 화면의 상태를 유지한다",
    arguments: [MainTabs.appCenter, .deviceList, .deviceLogging]
  )
  func onboardingPreservesMainTabState(tab: MainTabs) async {
    // Given
    var initialState = AppFeature.State()
    initialState.mainTab = .init(currentTab: tab)
    let store = TestStore(initialState: initialState) {
      AppFeature().body
    }

    // When & Then
    await store.send(.child(.onboarding(.delegate(.environmentReadinessChanged(false)))))
    expectNoDifference(store.state.mainTab, initialState.mainTab)

    await store.send(.child(.onboarding(.delegate(.environmentReadinessChanged(true))))) {
      $0.isOnboardingPresented = false
    }
    expectNoDifference(store.state.mainTab, initialState.mainTab)
  }
}
