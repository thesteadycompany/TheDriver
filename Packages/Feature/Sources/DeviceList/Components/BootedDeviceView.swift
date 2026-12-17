import FeatureCore
import SwiftUI

struct BootedDeviceView: View {
  @Environment(\.theme) private var theme
  let devices: [SimulatorDevice]
  let action: (SimulatorDevice) -> Void

  private var columns: [GridItem] {
    Array(repeating: GridItem(.flexible(), spacing: theme.spacing.large), count: 3)
  }
  
  var body: some View {
    VStack(spacing: .zero) {
      if devices.isEmpty {
        emptyState
      } else {
        header
          .padding(.bottom, theme.spacing.medium)
        
        LazyVGrid(columns: columns, spacing: theme.spacing.large) {
          ForEach(devices) { device in
            DeviceCell(device: device) {
              action(device)
            }
          }
        }
      }
    }
  }

  private var header: some View {
    HStack(spacing: theme.spacing.small) {
      Text("실행 중인 기기")
        .typography(theme.typography.title.medium)
        .foregroundStyle(theme.color.foreground.primary)
      
      BrianBadge(title: "\(devices.count)")
        .badgeTone(.brand)

      Spacer()
    }
  }

  private var emptyState: some View {
    VStack(spacing: theme.spacing.small) {
      Image(systemName: "iphone.slash")
        .typography(theme.typography.title.medium)
        .foregroundStyle(theme.color.foreground.brand.normal)
        .padding(theme.spacing.medium)
        .background {
          Circle()
            .fill(theme.color.background.brand.weak.normal)
        }
      
      Text("실행 중인 기기가 없습니다")
        .typography(theme.typography.label.large)
        .foregroundStyle(theme.color.foreground.primary)
      
      Text("기기를 실행하면 여기에 표시됩니다")
        .typography(theme.typography.body.large)
        .foregroundStyle(theme.color.foreground.secondary)
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity)
    .padding(theme.spacing.small)
    .cardContainer()
  }
}
