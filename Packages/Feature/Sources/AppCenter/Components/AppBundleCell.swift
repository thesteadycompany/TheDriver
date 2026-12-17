import Entities
import FeatureCore
import SwiftUI

public struct AppBundleCellModel: Equatable, Identifiable, Sendable {
  public var id: String { appBundle.id }
  public let appBundle: AppBundle
  public var iOSDevice: SimulatorDevice?
  public var androidDevice: EmulatorDevice?

  public init(
    appBundle: AppBundle,
    iOSDevice: SimulatorDevice? = nil,
    androidDevice: EmulatorDevice? = nil
  ) {
    self.appBundle = appBundle
    self.iOSDevice = iOSDevice
    self.androidDevice = androidDevice
  }
}

struct AppBundleCell: View {
  @Environment(\.theme) private var theme
  let model: AppBundleCellModel
  let device: () -> Void
  let install: () -> Void
  
  var body: some View {
    VStack(alignment: .leading, spacing: theme.spacing.large) {
      HStack(spacing: theme.spacing.medium) {
        appIcon
        
        titleView
      }
      
      deviceButton
      installButton
    }
    .cardContainer()
  }
  
  private var appIcon: some View {
    Image(
      nsImage: NSWorkspace.shared.icon(forFile: model.appBundle.url.path)
    )
    .resizable()
    .frame(
      width: theme.spacing.xxLarge * 2,
      height: theme.spacing.xxLarge * 2
    )
  }
  
  private var titleView: some View {
    Text(model.appBundle.name)
      .typography(theme.typography.label.large)
      .foregroundStyle(theme.color.foreground.primary)
      .frame(maxWidth: .infinity, alignment: .leading)
  }
  
  private var deviceButton: some View {
    Button(action: device) {
      HStack {
        Text(deviceTitle)
          .lineLimit(1)
          .truncationMode(.middle)
          .frame(maxWidth: .infinity, alignment: .leading)

        Image(systemName: "chevron.down")
      }
    }
    .buttonStyle(.brian(.weak))
    .buttonSize(.small)
    .help(deviceTitle)
  }
  
  private var installButton: some View {
    Button(action: install) {
      Text("설치 및 실행")
        .frame(maxWidth: .infinity)
    }
    .buttonStyle(.brian(.solid))
    .buttonTone(.brand)
    .buttonSize(.small)
    .disabled(isInstallDisabled)
  }

  private var deviceTitle: String {
    if model.appBundle.platform == .android {
      return model.androidDevice?.displayName ?? "기기를 선택해 주세요"
    }
    return model.iOSDevice?.name ?? "기기를 선택해 주세요"
  }

  private var isInstallDisabled: Bool {
    switch model.appBundle.platform {
    case .ios:
      model.iOSDevice == nil
    case .android:
      model.androidDevice == nil
    }
  }
}
