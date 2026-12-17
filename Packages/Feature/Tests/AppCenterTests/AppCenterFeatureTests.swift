import AppBundleClient
import EmulatorClient
import FeatureCore
import Foundation
import SimulatorClient
import Testing
import Toast

@testable import AppCenter

@Suite("앱 센터")
@MainActor
struct AppCenterFeatureTests {
  @Test("업로드를 누르면 파일 선택 창을 표시한다")
  func tappingUploadPresentsFileImporter() async {
    // Given
    let store = TestStore(initialState: AppCenterFeature.State()) {
      AppCenterFeature().body
    }

    // When & Then
    await store.send(.view(.uploadTapped)) {
      $0.isFileImporterPresented = true
    }
  }

  @Test("새 파일을 열면 기존 앱을 새 앱으로 교체한다")
  func selectingFileReplacesExistingApp() async {
    // Given
    let existing = AppBundleCellModel(appBundle: makeIOSBundle(id: "com.example.existing", name: "Existing"))
    let newBundle = makeIOSBundle(id: "com.example.new", name: "New")
    let store = TestStore(initialState: makeState(model: existing)) {
      AppCenterFeature().body
    } withDependencies: {
      $0[AppBundleClient.self].appBundle = { _ in newBundle }
    }

    // When
    await store.send(.view(.fileSelected(.success(newBundle.url))))

    // Then
    await store.receive(\.local.setModels) {
      $0.models = [.init(appBundle: newBundle)]
    }
  }

  @Test("지원하지 않는 파일을 열면 기존 앱을 유지하고 경고를 표시한다")
  func selectingUnsupportedFilePreservesAppAndShowsWarning() async throws {
    // Given
    let existing = AppBundleCellModel(appBundle: makeIOSBundle(id: "com.example.existing", name: "Existing"))
    let invalidFile = URL(fileURLWithPath: "/tmp/Invalid.txt")
    let toasts = LockIsolated<[Toast]>([])
    let store = TestStore(initialState: makeState(model: existing)) {
      AppCenterFeature().body
    } withDependencies: {
      $0[AppBundleClient.self].appBundle = { _ in throw AppBundleError.notSupportedFormat }
      $0[ToastClient.self].show = { toast in
        toasts.withValue { $0.append(toast) }
      }
    }

    // When
    await store.send(.view(.fileSelected(.success(invalidFile))))
    await store.finish()

    // Then
    expectNoDifference(store.state.models, [existing])
    try #require(toasts.value.count == 1)
    #expect(toasts.value[0].style == .warning)
    #expect(toasts.value[0].message == "지원하지 않는 파일입니다. (.app, .apk)")
  }

  @Test("iOS 앱을 설치하고 실행하면 실행 중인 앱과 시뮬레이터를 기록한다")
  func launchingIOSAppRecordsRunningApp() async {
    // Given
    let device = SimulatorDevice(
      udid: "SIM-UDID",
      name: "iPhone 16",
      os: "18.2",
      state: .booted,
      isAvailable: true
    )
    let model = AppBundleCellModel(appBundle: makeIOSBundle(), iOSDevice: device)
    let store = TestStore(initialState: makeState(model: model)) {
      AppCenterFeature().body
    } withDependencies: {
      $0[SimulatorClient.self].installApp = { _, _ in }
      $0[SimulatorClient.self].launchApp = { _, _, _, _ in "ok" }
    }

    // When
    await store.send(.view(.installTapped(model)))

    // Then
    await store.receive(\.local.setRunningApp) {
      $0.$runningApp.withLock {
        $0 = .init(
          platform: .ios,
          bundleId: "com.example.ios",
          processName: "iOSApp",
          displayName: "iOSApp",
          deviceId: "SIM-UDID"
        )
      }
    }
  }

  @Test("선택한 에뮬레이터에 APK를 설치하고 실행하면 실행 중인 앱과 기기를 기록한다")
  func launchingAndroidAppInstallsAPKAndRecordsRunningApp() async {
    // Given
    let model = AppBundleCellModel(appBundle: makeAndroidBundle(), androidDevice: makeAndroidDevice())
    let operations = LockIsolated<[AndroidOperation]>([])
    let store = TestStore(initialState: makeState(model: model)) {
      AppCenterFeature().body
    } withDependencies: {
      $0[EmulatorClient.self].installAPK = { serial, path in
        operations.withValue { $0.append(.install(serial: serial, path: path)) }
      }
      $0[EmulatorClient.self].launchApp = { serial, package in
        operations.withValue { $0.append(.launch(serial: serial, package: package)) }
      }
    }

    // When
    await store.send(.view(.installTapped(model)))

    // Then
    await store.receive(\.local.setRunningApp) {
      $0.$runningApp.withLock {
        $0 = .init(
          platform: .android,
          bundleId: "com.example.android",
          processName: "com.example.android",
          displayName: "AndroidApp",
          deviceId: "EMU-1"
        )
      }
    }
    expectNoDifference(operations.value, [
      .install(serial: "EMU-1", path: "/tmp/AndroidApp.apk"),
      .launch(serial: "EMU-1", package: "com.example.android"),
    ])
  }

  @Test("Android 앱에서 기기 선택을 누르면 Android 기기 선택 화면을 표시한다")
  func selectingDeviceForAndroidAppPresentsAndroidPicker() async {
    // Given
    let bundle = makeAndroidBundle()
    let model = AppBundleCellModel(appBundle: bundle)
    let store = TestStore(initialState: makeState(model: model)) {
      AppCenterFeature().body
    }

    // When & Then
    await store.send(.view(.deviceTapped(model))) {
      $0.androidDevicePicker = .init(appBundle: bundle, current: nil)
    }
  }

  @Test("Android 기기 선택을 저장하면 앱에 기기를 연결하고 선택 화면을 닫는다")
  func savingAndroidDeviceUpdatesAppAndDismissesPicker() async {
    // Given
    let bundle = makeAndroidBundle()
    let device = makeAndroidDevice()
    var initialState = makeState(model: .init(appBundle: bundle))
    initialState.androidDevicePicker = .init(appBundle: bundle, current: nil)
    let store = TestStore(initialState: initialState) {
      AppCenterFeature().body
    }

    // When & Then
    await store.send(
      .child(.androidDevicePicker(.presented(.delegate(.saveTapped(appBundle: bundle, device: device)))))
    ) {
      $0.models[id: bundle.id]?.androidDevice = device
      $0.androidDevicePicker = nil
    }
  }

  @Test("Android 기기를 선택하지 않고 설치를 누르면 설치와 실행을 생략하고 경고를 표시한다")
  func installingWithoutAndroidDeviceSkipsInstallationAndShowsWarning() async throws {
    // Given
    let model = AppBundleCellModel(appBundle: makeAndroidBundle())
    let toasts = LockIsolated<[Toast]>([])
    let store = TestStore(initialState: makeState(model: model)) {
      AppCenterFeature().body
    } withDependencies: {
      $0[EmulatorClient.self].installAPK = { _, _ in
        Issue.record("기기를 선택하지 않았는데 APK 설치를 요청했습니다.")
      }
      $0[EmulatorClient.self].launchApp = { _, _ in
        Issue.record("기기를 선택하지 않았는데 앱 실행을 요청했습니다.")
      }
      $0[ToastClient.self].show = { toast in
        toasts.withValue { $0.append(toast) }
      }
    }

    // When
    await store.send(.view(.installTapped(model)))
    await store.finish()

    // Then
    try #require(toasts.value.count == 1)
    #expect(toasts.value[0].style == .warning)
    #expect(toasts.value[0].message == "선택된 기기가 없습니다.")
  }
}

private extension AppCenterFeatureTests {
  enum AndroidOperation: Equatable {
    case install(serial: String, path: String)
    case launch(serial: String, package: String)
  }

  func makeState(model: AppBundleCellModel) -> AppCenterFeature.State {
    var state = AppCenterFeature.State()
    state.$runningApp = Shared(value: nil)
    state.models = [model]
    return state
  }

  func makeIOSBundle(id: String = "com.example.ios", name: String = "iOSApp") -> AppBundle {
    AppBundle(
      id: id,
      platform: .ios,
      name: name,
      executableName: name,
      url: URL(fileURLWithPath: "/tmp/\(name).app")
    )
  }

  func makeAndroidBundle() -> AppBundle {
    AppBundle(
      id: "com.example.android",
      platform: .android,
      name: "AndroidApp",
      executableName: "",
      url: URL(fileURLWithPath: "/tmp/AndroidApp.apk")
    )
  }

  func makeAndroidDevice() -> EmulatorDevice {
    EmulatorDevice(serial: "EMU-1", name: "Pixel 8", state: .booted, apiLevel: 34)
  }
}
