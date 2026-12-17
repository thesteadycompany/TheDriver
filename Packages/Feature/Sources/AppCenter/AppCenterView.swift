import AndroidDevicePicker
import DevicePicker
import FeatureCore
import SwiftUI
import UniformTypeIdentifiers

@ViewAction(for: AppCenterFeature.self)
public struct AppCenterView: View {
  @Environment(\.theme) private var theme
  @Environment(\.scenePhase) private var scenePhase
  @Bindable public var store: StoreOf<AppCenterFeature>

  public init(store: StoreOf<AppCenterFeature>) {
    self.store = store
  }

  public var body: some View {
    ScrollView {
      VStack(spacing: theme.spacing.large) {
        AppCenterUploadButton {
          send(.uploadTapped)
        } onDropAppURLs: { urls in
          send(.filesSelected(.success(urls)))
        }
        .disabled(store.isBusy || !store.isLoaded)

        if let message = store.storageError {
          HStack {
            Text(message)
            Spacer()
            Button("다시 시도") {
              send(.retryStorage)
            }
            .buttonStyle(.brian(.weak))
            .disabled(store.isBusy)
          }
          .cardContainer()
        }
        if store.isReadingFiles {
          ProgressView("보관함 확인 중")
            .controlSize(.small)
        }

        LazyVGrid(
          columns: [GridItem(.adaptive(minimum: 280), spacing: theme.spacing.large)],
          alignment: .leading,
          spacing: theme.spacing.large
        ) {
          ForEach(store.library.sortedEntries) { entry in
            AppBundleCell(
              entry: entry,
              device: store.library.devices[entry.bundle.deviceKey],
              deviceMissing: store.missingDevices.contains(entry.bundle.deviceKey),
              fileError: store.fileErrors[entry.id],
              stage: store.progress?.id == entry.id ? store.progress?.stage : nil,
              isBusy: store.isBusy,
              showsLogs: store.lastLaunchedID == entry.id,
              action: { send($0) }
            )
          }
        }
      }
      .padding(.horizontal, theme.spacing.xLarge)
      .padding(.vertical, theme.spacing.xxLarge)
    }
    .background(theme.color.background.base)
    .onAppear {
      send(.refresh)
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .active {
        send(.refresh)
      }
    }
    .fileImporter(
      isPresented: $store.isFileImporterPresented,
      allowedContentTypes: [.applicationBundle, UTType(filenameExtension: "apk") ?? .data],
      allowsMultipleSelection: store.replacingID == nil,
      onCompletion: { send(.filesSelected($0)) },
      onCancellation: { send(.filesSelected(.success([]))) }
    )
    .sheet(item: $store.scope(state: \.devicePicker, action: \.child.devicePicker)) {
      DevicePickerView(store: $0)
    }
    .sheet(item: $store.scope(state: \.androidDevicePicker, action: \.child.androidDevicePicker)) {
      AndroidDevicePickerView(store: $0)
    }
  }
}
