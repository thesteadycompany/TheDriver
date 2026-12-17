import FeatureCore
import SwiftUI

@ViewAction(for: DeviceListFeature.self)
public struct DeviceListView: View {
  @Environment(\.theme) private var theme
  public let store: StoreOf<DeviceListFeature>
  
  public init(store: StoreOf<DeviceListFeature>) {
    self.store = store
  }
  
  public var body: some View {
    ScrollView {
      VStack(spacing: theme.spacing.xxLarge) {
        filterView

        if store.selectedFilter.showsIOS {
          BootedDeviceView(devices: store.filteredIOSBootedDevices) {
            send(.iOSDeviceTapped($0))
          }

          ForEach(store.filteredIOSShutdownGroups) { group in
            DeviceGroupView(group: group) {
              send(.iOSDeviceTapped($0))
            }
          }
        }

        if store.selectedFilter.showsAndroid {
          androidDevicesView
        }
      }
      .padding(.horizontal, theme.spacing.xLarge)
      .padding(.vertical, theme.spacing.xxLarge)
    }
    .onAppear {
      send(.onAppear)
    }
    .background(theme.color.background.base)
  }

  private var filterView: some View {
    HStack(spacing: theme.spacing.small) {
      ForEach(DeviceListFeature.DeviceFilter.allCases) { filter in
        BrianChip(isSelected: store.selectedFilter == filter) {
          send(.filterTapped(filter))
        } label: {
          Text(filter.title)
            .frame(maxWidth: .infinity)
        }
        .accessibilityAddTraits(store.selectedFilter == filter ? .isSelected : [])
      }
    }
  }

  private var androidDevicesView: some View {
    VStack(spacing: .zero) {
      HStack(spacing: theme.spacing.small) {
        Text("Android 기기")
          .typography(theme.typography.title.medium)
          .foregroundStyle(theme.color.foreground.primary)

        BrianBadge(title: "\(store.filteredAndroidBootedDevices.count + store.filteredAndroidShutdownDevices.count)")
          .badgeTone(.brand)

        Spacer()
      }
      .padding(.bottom, theme.spacing.medium)

      if store.filteredAndroidBootedDevices.isEmpty && store.filteredAndroidShutdownDevices.isEmpty {
        Text("표시할 Android 에뮬레이터가 없습니다.")
          .typography(theme.typography.body.large)
          .foregroundStyle(theme.color.foreground.secondary)
          .frame(maxWidth: .infinity, alignment: .leading)
          .cardContainer()
      } else {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3)) {
          ForEach(store.filteredAndroidBootedDevices + store.filteredAndroidShutdownDevices) { device in
            androidDeviceCell(device)
          }
        }
      }
    }
  }

  private func androidDeviceCell(_ device: EmulatorDevice) -> some View {
    VStack(alignment: .leading, spacing: .zero) {
      HStack(spacing: theme.spacing.xSmall) {
        DeviceStateBadge(state: device.state)
        BrianBadge(title: "Android")
      }

      Text(device.displayName)
        .typography(theme.typography.label.large)
        .foregroundStyle(theme.color.foreground.primary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, theme.spacing.small)

      Text(device.serial)
        .typography(theme.typography.body.small)
        .foregroundStyle(theme.color.foreground.secondary)
        .lineLimit(1)
        .truncationMode(.middle)
        .padding(.top, theme.spacing.small)

      Button {
        send(.androidDeviceTapped(device))
      } label: {
        Text(device.state.isBooted ? "종료하기" : "실행하기")
      }
      .buttonStyle(.brian(.solid))
      .buttonTone(.brand)
      .buttonSize(.small)
      .padding(.top, theme.spacing.large)
    }
    .cardContainer()
  }
}
