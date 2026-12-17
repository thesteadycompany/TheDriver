import AndroidDevicePicker
import DevicePicker
import FeatureCore
import SwiftUI
import UniformTypeIdentifiers

@ViewAction(for: AppCenterFeature.self)
public struct AppCenterView: View {
  @Environment(\.theme) private var theme
  @Bindable public var store: StoreOf<AppCenterFeature>
  private var columns: [GridItem] {
    [GridItem(.adaptive(minimum: 220), spacing: theme.spacing.large)]
  }

  private let importableTypes: [UTType] = [UTType.applicationBundle, UTType(filenameExtension: "apk")].compactMap { $0 }
  
  public init(store: StoreOf<AppCenterFeature>) {
    self.store = store
  }
  
  public var body: some View {
    ScrollView {
      VStack(spacing: theme.spacing.xxLarge) {
        AppCenterUploadButton {
          send(.uploadTapped)
        } onDropAppURL: { url in
          send(.fileSelected(.success(url)))
        }
        
        LazyVGrid(columns: columns, spacing: theme.spacing.large) {
          ForEach(store.models) { model in
            AppBundleCell(model: model) {
              send(.deviceTapped(model))
            } install: {
              send(.installTapped(model))
            }
          }
        }
      }
      .padding(.horizontal, theme.spacing.xLarge)
      .padding(.vertical, theme.spacing.xxLarge)
    }
    .background(theme.color.background.base)
    .fileImporter(
      isPresented: $store.isFileImporterPresented,
      allowedContentTypes: importableTypes
    ) {
      send(.fileSelected($0))
    }
    .sheet(
      item: $store.scope(state: \.devicePicker, action: \.child.devicePicker)
    ) {
      DevicePickerView(store: $0)
    }
    .sheet(
      item: $store.scope(state: \.androidDevicePicker, action: \.child.androidDevicePicker)
    ) {
      AndroidDevicePickerView(store: $0)
    }
  }
}
