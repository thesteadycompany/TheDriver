import FeatureCore
import SwiftUI

@ViewAction(for: DevicePickerFeature.self)
public struct DevicePickerView: View {
  @Environment(\.theme) private var theme
  public let store: StoreOf<DevicePickerFeature>
  
  public init(store: StoreOf<DevicePickerFeature>) {
    self.store = store
  }
  
  public var body: some View {
    VStack {
      DevicePickerHeaderView(
        appBundle: store.appBundle,
        isEnabled: store.current != nil
      ) {
        send(.saveTapped)
      }
      .padding(.horizontal, theme.spacing.xLarge)
      
      ScrollView {
        ForEach(store.devices) { device in
          DevicePickerCell(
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
