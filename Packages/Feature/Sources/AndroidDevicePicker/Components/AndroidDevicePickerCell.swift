import FeatureCore
import SwiftUI

struct AndroidDevicePickerCell: View {
  @Environment(\.theme) private var theme
  let device: EmulatorDevice
  let isCurrent: Bool
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      VStack(alignment: .leading, spacing: theme.spacing.small) {
        Text(deviceStateTitle)
          .typography(theme.typography.body.small)
          .foregroundStyle(theme.color.foreground.secondary)

        Text(device.displayName)
          .typography(theme.typography.body.large)
          .foregroundStyle(theme.color.foreground.primary)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      .cardContainer(isSelected: isCurrent)
    }
    .buttonStyle(.press)
    .accessibilityAddTraits(isCurrent ? .isSelected : [])
  }

  private var deviceStateTitle: String {
    guard device.state.isBooted else {
      return "종료됨 · 설치 시 자동 부팅"
    }
    if let apiLevel = device.apiLevel {
      return "실행 중 (API \(apiLevel))"
    }
    return "실행 중"
  }
}
