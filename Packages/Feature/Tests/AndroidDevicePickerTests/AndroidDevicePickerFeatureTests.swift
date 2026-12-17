import FeatureCore
import Foundation
import Testing

@testable import AndroidDevicePicker

@Suite("Android 기기 선택")
@MainActor
struct AndroidDevicePickerFeatureTests {
  @Test("기기를 선택하면 현재 선택된 기기가 변경된다")
  func selectingDeviceUpdatesCurrentDevice() async {
    // Given
    let appBundle = AppBundle(
      id: "com.example.android",
      platform: .android,
      name: "AndroidApp",
      executableName: "",
      url: URL(fileURLWithPath: "/tmp/AndroidApp.apk")
    )
    let device = EmulatorDevice(
      serial: "EMU-1",
      name: "Pixel 8",
      state: .booted,
      apiLevel: 34
    )
    let store = TestStore(
      initialState: AndroidDevicePickerFeature.State(appBundle: appBundle)
    ) {
      AndroidDevicePickerFeature().body
    }

    // When & Then
    await store.send(.view(.deviceTapped(device))) {
      $0.current = device
    }
  }
}
