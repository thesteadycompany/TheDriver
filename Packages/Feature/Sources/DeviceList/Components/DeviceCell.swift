import FeatureCore
import SwiftUI

struct DeviceCell: View {
  @Environment(\.theme) private var theme
  let device: SimulatorDevice
  let action: () -> Void
  
  private var buttonTitle: String {
    if !device.isAvailable {
      return "사용 불가능"
    }
    switch device.state {
    case .booted: return "종료하기"
    case .shutdown: return "실행하기"
    }
  }
  
  var body: some View {
    VStack(alignment: .leading, spacing: .zero) {
      HStack(spacing: theme.spacing.xSmall) {
        DeviceStateBadge(state: device.state)
        BrianBadge(title: device.os)
      }
      
      titleView
        .padding(.top, theme.spacing.small)
      
      actionButton
        .padding(.top, theme.spacing.large)
    }
    .cardContainer()
  }
  
  private var titleView: some View {
    Text(device.name)
      .typography(theme.typography.label.large)
      .foregroundStyle(theme.color.foreground.primary)
      .frame(maxWidth: .infinity, alignment: .leading)
  }
  
  private var actionButton: some View {
    Button(action: action) {
      Text(buttonTitle)
    }
    .buttonStyle(.brian(.solid))
    .buttonTone(.brand)
    .buttonSize(.small)
    .disabled(!device.isAvailable)
  }
}
