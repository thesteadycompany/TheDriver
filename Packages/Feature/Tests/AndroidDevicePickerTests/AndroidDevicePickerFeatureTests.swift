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
      $0.selectedID = device.avdName
      $0.current = device
    }
  }
}

extension AndroidDevicePickerFeatureTests {
  @Test("종료된 AVD도 선택할 수 있고 재부팅 시 새 serial로 선택을 복원한다")
  func restoringSelectionMatchesAVDName() async {
    // Given
    let bundle = AppBundle(
      id: "demo",
      platform: .android,
      name: "앱",
      executableName: "",
      url: URL(fileURLWithPath: "/tmp/Demo.apk")
    )
    let stopped = EmulatorDevice(serial: "avd:Pixel", name: "Pixel", state: .shutdown)
    let online = EmulatorDevice(serial: "emulator-5556", name: "Pixel", state: .booted)
    let store = TestStore(initialState: AndroidDevicePickerFeature.State(appBundle: bundle, selectedID: "Pixel")) {
      AndroidDevicePickerFeature().body
    }

    // When & Then
    await store.send(.local(.setDevices(.init(bootedDevices: [], shutdownDevices: [stopped])))) {
      $0.devices = [stopped]
      $0.current = stopped
    }
    await store.send(.local(.setDevices(.init(bootedDevices: [online], shutdownDevices: [])))) {
      $0.devices = [online]
      $0.current = online
    }
  }
}
