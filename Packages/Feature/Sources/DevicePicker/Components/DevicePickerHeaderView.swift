import FeatureCore
import SwiftUI

struct DevicePickerHeaderView: View {
  @Environment(\.theme) private var theme
  let appBundle: AppBundle
  let isEnabled: Bool
  let action: () -> Void
  
  var body: some View {
    HStack {
      appIcon
      
      titleView
      
      Spacer()
      
      actionButton
    }
  }
  
  private var appIcon: some View {
    Image(
      nsImage: NSWorkspace.shared.icon(forFile: appBundle.url.path)
    )
    .resizable()
    .frame(
      width: theme.spacing.xxLarge * 2,
      height: theme.spacing.xxLarge * 2
    )
  }
  
  private var titleView: some View {
    Text(appBundle.name)
      .typography(theme.typography.label.large)
      .foregroundStyle(theme.color.foreground.primary)
  }
  
  private var actionButton: some View {
    Button(action: action) {
      Text("저장하기")
    }
    .buttonStyle(.brian(.solid))
    .buttonTone(.brand)
    .buttonSize(.small)
    .disabled(!isEnabled)
  }
}
