import FeatureCore
import SwiftUI

@ViewAction(for: AndroidDevicePickerFeature.self)
public struct AndroidDevicePickerView: View {
  @Environment(\.theme) private var theme
  public let store: StoreOf<AndroidDevicePickerFeature>

  public init(store: StoreOf<AndroidDevicePickerFeature>) {
    self.store = store
  }

  public var body: some View {
    VStack {
      AndroidDevicePickerHeaderView(
        appBundle: store.appBundle,
        isEnabled: store.current != nil
      ) {
        send(.saveTapped)
      }
      .padding(.horizontal, theme.spacing.xLarge)

      ScrollView {
        ForEach(store.devices) { device in
          AndroidDevicePickerCell(
            device: device,
            isCurrent: store.current == device
          ) {
            send(.deviceTapped(device))
          }
          .padding(.horizontal, theme.spacing.xLarge)
        }
      }
    }
    .padding(.vertical, theme.spacing.xxLarge)
    .background(theme.color.background.base)
    .onAppear {
      send(.onAppear)
    }
  }
}
