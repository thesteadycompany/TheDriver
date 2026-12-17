import FeatureCore
import XCTest

@testable import App

@MainActor
final class AppFeatureTests: XCTestCase {
  func testOnboardingVisibilityFollowsDelegateReadiness() async {
    let store = TestStore(initialState: .init()) {
      AppFeature().body
    }

    XCTAssertTrue(store.state.isOnboardingPresented)

    await store.send(.child(.onboarding(.delegate(.environmentReadinessChanged(false)))))
    XCTAssertTrue(store.state.isOnboardingPresented)

    await store.send(.child(.onboarding(.delegate(.environmentReadinessChanged(true))))) {
      $0.isOnboardingPresented = false
    }
  }

  func testMainTabStateStaysIntactWhenOnboardingToggles() async {
    var initialState = AppFeature.State()
    initialState.mainTab = .init(currentTab: .appCenter)

    let store = TestStore(initialState: initialState) {
      AppFeature().body
    }

    await store.send(.child(.onboarding(.delegate(.environmentReadinessChanged(false)))))
    XCTAssertEqual(store.state.mainTab, initialState.mainTab)

    await store.send(.child(.onboarding(.delegate(.environmentReadinessChanged(true))))) {
      $0.isOnboardingPresented = false
    }
    XCTAssertEqual(store.state.mainTab, initialState.mainTab)
  }
}
