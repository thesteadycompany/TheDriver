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
      $0.current = device
    }
  }
}
