import EmulatorClient
import FeatureCore
import SimulatorClient
import Testing

@testable import DeviceList

@Suite("기기 목록")
@MainActor
struct DeviceListFeatureTests {
  @Test("종료된 Android 기기를 켜면 표시 이름 대신 원래 AVD 이름으로 부팅한다")
  func bootingAndroidDeviceUsesRawAVDName() async {
    // Given
    let bootedName = LockIsolated<String?>(nil)
    let (responses, continuation) = AsyncStream<EmulatorClient.Devices>.makeStream()
    let device = EmulatorDevice(
      serial: "avd:Medium_Phone_API_36.1",
      name: "Medium Phone API 36.1",
      avdName: "Medium_Phone_API_36.1",
      state: .shutdown
    )

    var initialState = DeviceListFeature.State()
    initialState.androidShutdownDevices = [device]

    let store = TestStore(initialState: initialState) {
      DeviceListFeature().body
    } withDependencies: {
      $0[EmulatorClient.self].bootDevice = { avdName in
        bootedName.setValue(avdName)
      }
      $0[EmulatorClient.self].requestDevices = {
        var iterator = responses.makeAsyncIterator()
        return try #require(await iterator.next())
      }
      $0[SimulatorClient.self].requestDevices = {
        .init(bootedDevices: [], shutdownGroups: [])
      }
    }

    // When
    await store.send(.view(.androidDeviceTapped(device)))

    // Then
    await store.receive(\.local.reload)
    #expect(bootedName.value == "Medium_Phone_API_36.1")

    // 병렬로 요청한 목록 중 iOS 응답을 먼저 처리한 뒤 Android 응답을 보낸다.
    await store.receive(\.local.setIOSDevices)
    continuation.yield(.init(bootedDevices: [], shutdownDevices: [device]))
    continuation.finish()
    await store.receive(\.local.setAndroidDevices)
    await store.finish()
  }
}
