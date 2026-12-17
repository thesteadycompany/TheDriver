import FeatureCore
import MainTab
import Onboarding
import SwiftUI

public struct AppView: View {
  @Environment(\.theme) private var theme
  @Bindable public var store: StoreOf<AppFeature>
  
  public init(store: StoreOf<AppFeature>) {
    self.store = store
  }
  
  public var body: some View {
    MainTabView(
      store: store.scope(state: \.mainTab, action: \.child.mainTab)
    )
    .sheet(isPresented: $store.isOnboardingPresented) {
      OnboardingView(
        store: store.scope(state: \.onboarding, action: \.child.onboarding)
      )
      .interactiveDismissDisabled(store.onboarding.isEnvironmentReady == false)
    }
    .tint(theme.color.foreground.brand.normal)
    .background(theme.color.background.base)
    .frame(minWidth: 800, minHeight: 400)
  }
}
