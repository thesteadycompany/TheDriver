import AppBundleClient
import AppLibraryClient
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
  @Test("추가 버튼을 누르면 여러 파일을 선택할 수 있다")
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

  @Test("잘못된 파일과 같은 앱의 빌드를 함께 열면 유효한 경로만 중복 없이 추가한다")
  func importingMultipleBuildsPreservesOtherEntries() async {
    // Given
    let initial = makeState()
    let first = initial.library.entries[0].bundle
    let second = makeBundle(build: "2")
    let invalid = URL(fileURLWithPath: "/tmp/invalid.txt")
    let warnings = LockIsolated<[String]>([])
    let store = TestStore(initialState: initial) {
      AppCenterFeature().body
    } withDependencies: {
      $0.uuid = .incrementing
      $0[AppLibraryClient.self].save = { _ in }
      $0[AppBundleClient.self].appBundle = { url in
        if url == invalid {
          throw AppBundleError.notSupportedFormat
        }
        return url == first.url ? first : second
      }
      $0[ToastClient.self].show = { toast in
        warnings.withValue { $0.append(toast.message) }
      }
    }

    // When & Then
    await store.send(.view(.filesSelected(.success([first.url, invalid, second.url, second.url])))) {
      $0.isReadingFiles = true
    }
    await store.receive(\.local.imported) {
      $0.isReadingFiles = false
      $0.library.entries.insert(.init(id: UUID(0), bundle: second), at: 0)
    }
    #expect(warnings.value.first?.contains("invalid.txt") == true)
  }

  @Test("재시작 후 변경된 빌드를 갱신하고 사라진 기기는 다시 선택하도록 안내한다")
  func restoringRefreshesFileAndDetectsMissingDevice() async {
    // Given
    let library = makeState().library
    let updated = makeBundle(build: "3", path: "1")
    let store = TestStore(initialState: AppCenterFeature.State()) {
      AppCenterFeature().body
    } withDependencies: {
      $0[AppLibraryClient.self].load = { library }
      $0[AppLibraryClient.self].save = { _ in }
      $0[AppBundleClient.self].refresh = { _ in updated }
      $0[SimulatorClient.self].requestDevices = { .init(bootedDevices: [], shutdownGroups: []) }
      $0[ToastClient.self].show = { _ in }
    }

    // When & Then
    await store.send(.view(.refresh)) {
      $0.isLoaded = true
      $0.library = library
      $0.isReadingFiles = true
    }
    await store.receive(\.local.refreshed) {
      $0.library.entries[0].bundle = updated
      $0.isReadingFiles = false
      $0.missingDevices = [updated.deviceKey]
    }
  }

  @Test("읽기에 실패한 보관함은 등록으로 덮어쓰지 않고 다시 불러올 수 있다")
  func failedLoadProtectsExistingStorage() async {
    // Given
    let store = TestStore(initialState: AppCenterFeature.State()) {
      AppCenterFeature().body
    } withDependencies: {
      $0[AppLibraryClient.self].load = { throw AppBundleError.missingFile }
    }

    // When & Then
    await store.send(.view(.refresh)) {
      $0.storageError = "보관함을 열지 못했습니다. \(AppBundleError.missingFile.localizedDescription)"
    }
    await store.send(.view(.filesSelected(.success([makeBundle().url]))))
    store.dependencies[AppLibraryClient.self].load = { AppLibrary() }
    await store.send(.view(.retryStorage)) {
      $0.storageError = nil
      $0.isLoaded = true
    }
  }

  @Test("원본 파일이 없거나 식별자가 바뀌면 설치하지 않고 기존 항목을 유지한다", arguments: [true, false])
  func invalidSourceBlocksInstall(missing: Bool) async {
    // Given
    let initial = makeState()
    let changed = makeBundle(id: "changed")
    let store = TestStore(initialState: initial) {
      AppCenterFeature().body
    } withDependencies: {
      $0[AppBundleClient.self].refresh = { _ in
        if missing {
          throw AppBundleError.missingFile
        }
        return changed
      }
    }

    // When & Then
    await store.send(.view(.installTapped(UUID(1)))) {
      $0.progress = .init(id: UUID(1), stage: .preparing)
    }
    await store.receive(\.local.sourceFailed) {
      $0.progress = nil
      $0.fileErrors[UUID(1)] = (missing ? AppBundleError.missingFile : .changedIdentity).localizedDescription
    }
  }

  @Test("파일을 다시 선택하면 즐겨찾기와 이력을 보존하고 제거해도 실행 대상은 유지한다")
  func replacingAndRemovingOnlyChangesLibrary() async {
    // Given
    var initial = makeState()
    initial.library.entries[0].recordLaunch(at: .distantPast, on: device)
    initial.fileErrors[UUID(1)] = "없음"
    initial.$runningApp = Shared(value: running(.ios))
    let moved = makeBundle(path: "moved")
    let store = TestStore(initialState: initial) {
      AppCenterFeature().body
    } withDependencies: {
      $0[AppLibraryClient.self].save = { _ in }
      $0[AppBundleClient.self].appBundle = { _ in moved }
    }

    // When & Then
    await store.send(.view(.favoriteTapped(UUID(1)))) {
      $0.library.entries[0].isFavorite = true
    }
    await store.send(.view(.replaceTapped(UUID(1)))) {
      $0.replacingID = UUID(1)
      $0.isFileImporterPresented = true
    }
    await store.send(.view(.filesSelected(.success([moved.url])))) {
      $0.isReadingFiles = true
      $0.replacingID = nil
      $0.isFileImporterPresented = false
    }
    await store.receive(\.local.imported) {
      $0.isReadingFiles = false
      $0.fileErrors = [:]
      $0.library.entries[0].bundle = moved
    }
    await store.send(.view(.removeTapped(UUID(1)))) {
      $0.library.entries = []
    }
    #expect(store.state.runningApp == running(.ios))
  }

  @Test("Android 기기 선택을 저장하면 같은 플랫폼의 같은 앱만 기기를 공유한다")
  func savingDeviceSharesSelectionAcrossBuilds() async {
    // Given
    var initial = makeState(.android)
    let bundle = initial.library.entries[0].bundle
    let other = makeBundle(.android, build: "2")
    initial.library.entries.append(.init(id: UUID(2), bundle: other))
    let selected = EmulatorDevice(serial: "avd:Pixel_8", name: "Pixel_8", state: .shutdown)
    let store = TestStore(initialState: initial) {
      AppCenterFeature().body
    } withDependencies: {
      $0[AppLibraryClient.self].save = { _ in }
    }

    // When & Then
    await store.send(.view(.deviceTapped(UUID(1)))) {
      $0.androidDevicePicker = .init(appBundle: bundle, selectedID: "target")
    }
    await store.send(
      .child(
        .androidDevicePicker(
          .presented(.delegate(.saveTapped(appBundle: bundle, device: selected)))
        )
      )
    ) {
      $0.androidDevicePicker = nil
      $0.library.devices[bundle.deviceKey] = .init(id: "Pixel_8", name: "Pixel 8")
    }
    await store.send(.view(.deviceTapped(UUID(2)))) {
      $0.androidDevicePicker = .init(appBundle: other, selectedID: "Pixel_8")
    }
    #expect(store.state.library.devices[makeBundle().deviceKey] == nil)
  }

  @Test("기기 준비와 설치를 거쳐 실행에 성공하면 이력을 기록하고 로그 보기를 요청할 수 있다", arguments: [AppPlatform.ios, .android])
  func launchingTracksProgressAndUsesCurrentDevice(platform: AppPlatform) async {
    // Given
    let initial = makeState(platform)
    let clock = TestClock()
    let operations = LockIsolated<[String]>([])
    // 앞 단계 검증이 끝나기 전에 실행 성공이 공유 상태를 갱신하지 않도록 한다.
    let (launch, ready) = AsyncStream<Void>.makeStream()
    let ios = simulator
    let android = EmulatorDevice(serial: "emulator-5556", name: "target", state: .booted)
    let store = TestStore(initialState: initial) {
      AppCenterFeature().body
    } withDependencies: {
      $0.date.now = .distantPast
      $0.continuousClock = clock
      $0[AppBundleClient.self].refresh = { $0 }
      $0[AppLibraryClient.self].save = { _ in }
      $0[SimulatorClient.self].requestDevices = { .init(bootedDevices: [], shutdownGroups: [.init(device: ios)]) }
      $0[SimulatorClient.self].prepareDevice = { id in
        operations.withValue { $0.append("prepare \(id)") }
      }
      $0[SimulatorClient.self].installApp = { id, path in
        operations.withValue { $0.append("install \(id) \(path)") }
      }
      $0[SimulatorClient.self].launchApp = { id, bundle, _, _ in
        operations.withValue { $0.append("launch \(id) \(bundle)") }
        for await _ in launch {}
        return "ok"
      }
      $0[EmulatorClient.self].requestDevices = {
        if operations.value.isEmpty {
          return .init(
            bootedDevices: [],
            shutdownDevices: [.init(serial: "avd:target", name: "target", state: .shutdown)]
          )
        }
        return .init(bootedDevices: [android], shutdownDevices: [])
      }
      $0[EmulatorClient.self].bootDevice = { name in
        operations.withValue { $0.append("prepare \(name)") }
      }
      $0[EmulatorClient.self].isBootCompleted = { $0 == android.serial }
      $0[EmulatorClient.self].installAPK = { id, path in
        operations.withValue { $0.append("install \(id) \(path)") }
      }
      $0[EmulatorClient.self].launchApp = { id, bundle in
        operations.withValue { $0.append("launch \(id) \(bundle)") }
        for await _ in launch {}
      }
    }

    // When & Then
    await store.send(.view(.installTapped(UUID(1)))) {
      $0.progress = .init(id: UUID(1), stage: .preparing)
    }
    await store.receive(\.local.sourceChecked)
    if platform == .android {
      await store.send(.view(.installTapped(UUID(1))))
      await store.send(.view(.removeTapped(UUID(1))))
      await clock.advance(by: .seconds(2))
    }
    await store.receive(\.local.stageChanged) {
      $0.progress?.stage = .installing
    }
    await store.receive(\.local.stageChanged) {
      $0.progress?.stage = .launching
    }
    ready.finish()
    let expected = running(platform)
    await store.receive(\.local.launched) {
      $0.library.entries[0].recordLaunch(at: .distantPast, on: device)
      $0.progress?.stage = .completed
      $0.lastLaunchedID = UUID(1)
      $0.$runningApp.withLock { $0 = expected }
    }
    await store.receive(\.delegate.appLaunched)
    await store.send(.view(.logsTapped))
    await store.receive(\.delegate.showLogs)
    #expect(operations.value == [
      "prepare target",
      "install \(expected.deviceId) \(initial.library.entries[0].bundle.url.path)",
      "launch \(expected.deviceId) demo",
    ])
  }

  @Test("부팅이 180초 내에 완료되지 않으면 실패 단계를 표시하고 설치 잠금을 해제한다")
  func bootTimeoutAllowsRetry() async {
    // Given
    let clock = TestClock()
    let store = TestStore(initialState: makeState(.android)) {
      AppCenterFeature().body
    } withDependencies: {
      $0.continuousClock = clock
      $0[AppBundleClient.self].refresh = { $0 }
      $0[EmulatorClient.self].requestDevices = {
        .init(bootedDevices: [.init(serial: "emu", name: "target", state: .booted)], shutdownDevices: [])
      }
      $0[EmulatorClient.self].isBootCompleted = { _ in false }
    }

    // When & Then
    await store.send(.view(.installTapped(UUID(1)))) {
      $0.progress = .init(id: UUID(1), stage: .preparing)
    }
    await store.receive(\.local.sourceChecked)
    await clock.advance(by: .seconds(180))
    await store.receive(\.local.stageChanged) {
      $0.progress?.stage = .failed("기기 준비 실패 · 180초 안에 부팅되지 않았습니다. 다시 시도해 주세요.")
    }
    #expect(!store.state.isBusy)
  }

  @Test("기기 준비, 설치, 실행 단계별 오류는 이전 실행 대상과 이력을 바꾸지 않는다", arguments: ["기기 준비", "설치", "실행"])
  func failuresPreserveHistory(step: String) async {
    // Given
    let ios = simulator
    let failure = SimulatorError.nonZeroExit(code: 1, description: "실패")
    let initial = makeState()
    initial.$runningApp = Shared(value: running(.android))
    let store = TestStore(initialState: initial) {
      AppCenterFeature().body
    } withDependencies: {
      $0[AppBundleClient.self].refresh = { $0 }
      $0[SimulatorClient.self].requestDevices = { .init(bootedDevices: [ios], shutdownGroups: []) }
      $0[SimulatorClient.self].prepareDevice = { _ in
        if step == "기기 준비" {
          throw failure
        }
      }
      $0[SimulatorClient.self].installApp = { _, _ in
        if step == "설치" {
          throw failure
        }
      }
      $0[SimulatorClient.self].launchApp = { _, _, _, _ in throw failure }
    }

    // When & Then
    await store.send(.view(.installTapped(UUID(1)))) {
      $0.progress = .init(id: UUID(1), stage: .preparing)
    }
    await store.receive(\.local.sourceChecked)
    if step != "기기 준비" {
      await store.receive(\.local.stageChanged) {
        $0.progress?.stage = .installing
      }
    }
    if step == "실행" {
      await store.receive(\.local.stageChanged) {
        $0.progress?.stage = .launching
      }
    }
    await store.receive(\.local.stageChanged) {
      $0.progress?.stage = .failed("\(step) 실패 · \(failure.localizedDescription)")
    }
    #expect(store.state.runningApp == running(.android))
    #expect(store.state.library.entries[0].history.isEmpty)
  }

  @Test("즐겨찾기를 우선 정렬하고 각 빌드의 최근 실행 이력을 10건만 유지한다")
  func historyIsLimitedAndFavoritesSortFirst() {
    // Given
    var library = makeState().library
    var favorite = AppLibrary.Entry(id: UUID(2), bundle: makeBundle(build: "2"))
    favorite.isFavorite = true
    library.entries.append(favorite)

    // When
    for second in 0...10 {
      library.entries[0].recordLaunch(at: Date(timeIntervalSince1970: Double(second)), on: device)
    }

    // Then
    #expect(library.sortedEntries.map(\.id) == [UUID(2), UUID(1)])
    #expect(library.entries[0].history.count == 10)
    #expect(library.entries[0].history.last?.date == Date(timeIntervalSince1970: 1))
  }
}

private extension AppCenterFeatureTests {
  var device: AppLibrary.Device { .init(id: "target", name: "기기") }
  var simulator: SimulatorDevice {
    .init(udid: "target", name: "기기", os: "18", state: .shutdown, isAvailable: true)
  }

  func running(_ platform: AppPlatform) -> RunningApp {
    .init(
      platform: platform,
      bundleId: "demo",
      processName: "demo",
      displayName: "앱",
      deviceId: platform == .ios ? "target" : "emulator-5556"
    )
  }

  func makeState(_ platform: AppPlatform = .ios) -> AppCenterFeature.State {
    var state = AppCenterFeature.State()
    state.$runningApp = Shared(value: nil)
    state.isLoaded = true
    let bundle = makeBundle(platform)
    state.library.entries = [.init(id: UUID(1), bundle: bundle)]
    state.library.devices[bundle.deviceKey] = device
    return state
  }

  func makeBundle(
    _ platform: AppPlatform = .ios,
    id: String = "demo",
    build: String = "1",
    path: String? = nil
  ) -> AppBundle {
    let ext = platform == .ios ? "app" : "apk"
    return .init(
      id: id,
      platform: platform,
      name: "앱",
      executableName: "demo",
      url: URL(fileURLWithPath: "/tmp/\(path ?? build).\(ext)"),
      version: "1",
      buildNumber: build
    )
  }
}

extension AppCenterFeatureTests {
  @Test("저장 실패 시 변경 사항을 유지하고 다시 저장할 수 있다")
  func retryingSavePersistsPendingChanges() async {
    // Given
    let saved = LockIsolated<AppLibrary?>(nil)
    let store = TestStore(initialState: makeState()) {
      AppCenterFeature().body
    } withDependencies: {
      $0[AppLibraryClient.self].save = { _ in throw CocoaError(.fileWriteOutOfSpace) }
    }

    // When & Then
    await store.send(.view(.favoriteTapped(UUID(1)))) {
      $0.library.entries[0].isFavorite = true
      $0.storageError = "변경 사항을 저장하지 못했습니다. \(CocoaError(.fileWriteOutOfSpace).localizedDescription)"
    }
    store.dependencies[AppLibraryClient.self].save = { saved.setValue($0) }
    await store.send(.view(.retryStorage)) {
      $0.storageError = nil
    }
    #expect(saved.value == store.state.library)
  }

  @Test("기기 부팅 중 원본이 사라지면 설치하지 않고 파일 재선택을 안내한다")
  func sourceDisappearingDuringBootStopsInstall() async {
    // Given
    let prepared = LockIsolated(false)
    let ios = simulator
    let store = TestStore(initialState: makeState()) {
      AppCenterFeature().body
    } withDependencies: {
      $0[AppBundleClient.self].refresh = { bundle in
        if prepared.value {
          throw AppBundleError.missingFile
        }
        return bundle
      }
      $0[SimulatorClient.self].requestDevices = { .init(bootedDevices: [], shutdownGroups: [.init(device: ios)]) }
      $0[SimulatorClient.self].prepareDevice = { _ in prepared.setValue(true) }
    }

    // When & Then
    await store.send(.view(.installTapped(UUID(1)))) {
      $0.progress = .init(id: UUID(1), stage: .preparing)
    }
    await store.receive(\.local.sourceChecked)
    await store.receive(\.local.sourceFailed) {
      $0.progress = nil
      $0.fileErrors[UUID(1)] = AppBundleError.missingFile.localizedDescription
    }
  }
}
