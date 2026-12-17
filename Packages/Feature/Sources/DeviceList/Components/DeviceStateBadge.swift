import FeatureCore
import SwiftUI

struct DeviceStateBadge: View {
  let state: DeviceState

  var body: some View {
    BrianBadge(title: state.title)
      .badgeTone(state.isBooted ? .brand : .neutral)
  }
}

fileprivate extension DeviceState {
  var title: String {
    switch self {
    case .booted:
      "실행 중"
    case .shutdown:
      "사용 가능"
    }
  }
}
