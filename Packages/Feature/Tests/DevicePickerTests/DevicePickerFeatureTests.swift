import FeatureCore
import Foundation
import Testing

@testable import DevicePicker

@Suite("iOS 기기 선택")
@MainActor
struct DevicePickerFeatureTests {
  @Test("기기를 선택하면 현재 선택된 기기가 변경된다")
  func selectingDeviceUpdatesCurrentDevice() async {
    // Given
    let appBundle = AppBundle(
      id: "com.example.ios",
      platform: .ios,
      name: "iOSApp",
      executableName: "iOSApp",
      url: URL(fileURLWithPath: "/tmp/iOSApp.app")
    )
    let device = SimulatorDevice(
      udid: "SIM-UDID",
      name: "iPhone 16",
      os: "18.2",
      state: .booted,
      isAvailable: true
    )
    let store = TestStore(
      initialState: DevicePickerFeature.State(appBundle: appBundle)
    ) {
      DevicePickerFeature().body
    }

    // When & Then
    await store.send(.view(.deviceTapped(device))) {
      $0.selectedID = device.udid
      $0.current = device
    }
  }
}

extension DevicePickerFeatureTests {
  @Test("사용할 수 없는 시뮬레이터는 복원하거나 선택하지 않는다")
  func filteringUnavailableDevicesClearsSelection() async {
    // Given
    let bundle = AppBundle(
      id: "demo",
      platform: .ios,
      name: "앱",
      executableName: "Demo",
      url: URL(fileURLWithPath: "/tmp/Demo.app")
    )
    let unavailable = SimulatorDevice(udid: "A", name: "iPhone", os: "18", state: .shutdown, isAvailable: false)
    let store = TestStore(initialState: DevicePickerFeature.State(appBundle: bundle, current: unavailable)) {
      DevicePickerFeature().body
    }

    // When & Then
    await store.send(.local(.setDevices(.init(bootedDevices: [], shutdownGroups: [.init(device: unavailable)])))) {
      $0.current = nil
    }
    #expect(store.state.devices.isEmpty)
  }
}
