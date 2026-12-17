import FeatureCore
import SwiftUI

struct DevicePickerCell: View {
  @Environment(\.theme) private var theme
  let device: SimulatorDevice
  let isCurrent: Bool
  let action: () -> Void
  
  var body: some View {
    Button(action: action) {
      VStack(alignment: .leading, spacing: theme.spacing.small) {
        Text(device.os)
          .typography(theme.typography.body.small)
          .foregroundStyle(theme.color.foreground.secondary)
        
        Text(device.name)
          .typography(theme.typography.body.large)
          .foregroundStyle(theme.color.foreground.primary)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      .cardContainer(isSelected: isCurrent)
    }
    .buttonStyle(.press)
    .accessibilityAddTraits(isCurrent ? .isSelected : [])
  }
}
