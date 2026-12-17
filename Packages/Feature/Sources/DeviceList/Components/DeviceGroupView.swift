import FeatureCore
import SwiftUI

struct DeviceGroupView: View {
  @Environment(\.theme) private var theme
  let group: DeviceGroup
  let action: (SimulatorDevice) -> Void
  
  private let columns = Array(repeating: GridItem(.flexible()), count: 3)
  
  var body: some View {
    VStack(spacing: .zero) {
      Text(group.os)
        .typography(theme.typography.title.medium)
        .foregroundStyle(theme.color.foreground.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, theme.spacing.medium)
      
      LazyVGrid(columns: columns) {
        ForEach(group.devices) { device in
          DeviceCell(device: device) {
            action(device)
          }
        }
      }
    }
  }
}
