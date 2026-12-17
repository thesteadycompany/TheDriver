import EmulatorClient
import FeatureCore
import SimulatorClient
import Testing

@testable import DeviceLogging

@Suite("기기 로그")
@MainActor
struct DeviceLoggingFeatureTests {
  @Test("iOS 로그 화면을 열면 실행 중인 앱의 모든 로그 수준을 수집한다")
  func openingIOSLogsFiltersBySubsystemAndAllLogLevels() async {
    // Given
    let predicate = LockIsolated<String?>(nil)
    let (stream, continuation) = AsyncThrowingStream<String, Error>.makeStream()
    let store = TestStore(initialState: makeStateWithIOSRunningApp()) {
      DeviceLoggingFeature().body
    } withDependencies: {
      $0[SimulatorClient.self].requestDevices = {
        .init(bootedDevices: [], shutdownGroups: [])
      }
      $0[SimulatorClient.self].startLogging = { _, filter in
        predicate.setValue(filter)
        return stream
      }
      $0[SimulatorClient.self].stopLogging = {}
      $0[EmulatorClient.self].stopLogging = {}
    }

    // When & Then
    await store.send(.view(.onAppear)) {
      $0.isViewVisible = true
      $0.isLogging = true
    }

    await store.receive(\.local.reload)
    await store.receive(\.local.setDevices, [])

    continuation.yield("첫 로그")
    await store.receive(\.local.logReceived, "첫 로그") {
      $0.logLines = ["첫 로그"]
    }
    let expected = "subsystem == \"com.example.demo\" AND (messageType == debug OR messageType == info "
      + "OR messageType == default OR messageType == error OR messageType == fault)"
    #expect(predicate.value == expected)

    await store.send(.view(.onDisappear)) {
      $0.isViewVisible = false
      $0.isLogging = false
    }
    await store.finish()
  }

  @Test("시뮬레이터에 연결하면 수신 순서대로 로그를 표시하고 스트림 종료 시 수집을 멈춘다")
  func connectingToSimulatorReceivesLogsInOrder() async {
    // Given
    let device = makeBootedSimulator()
    let store = TestStore(initialState: makeStateWithIOSRunningApp()) {
      DeviceLoggingFeature().body
    } withDependencies: {
      $0[SimulatorClient.self].startLogging = { _, _ in
        AsyncThrowingStream { continuation in
          continuation.yield("첫 번째 로그")
          continuation.yield("두 번째 로그")
          continuation.finish()
        }
      }
    }

    // When & Then
    await store.send(.view(.connectTapped(device))) {
      $0.connectedDevice = device
      $0.isLogging = true
    }

    await store.receive(\.local.logReceived, "첫 번째 로그") {
      $0.logLines = ["첫 번째 로그"]
    }

    await store.receive(\.local.logReceived, "두 번째 로그") {
      $0.logLines = ["첫 번째 로그", "두 번째 로그"]
    }

    await store.receive(\.local.loggingStopped) {
      $0.isLogging = false
    }
  }

  @Test("시뮬레이터 로그 수신에 실패하면 오류를 표시하고 수집을 멈춘다")
  func failedSimulatorStreamShowsErrorAndStopsLogging() async {
    // Given
    let device = makeBootedSimulator()
    let store = TestStore(initialState: makeStateWithIOSRunningApp()) {
      DeviceLoggingFeature().body
    } withDependencies: {
      $0[SimulatorClient.self].startLogging = { _, _ in
        AsyncThrowingStream { continuation in
          continuation.finish(
            throwing: SimulatorError.nonZeroExit(code: 1, description: "predicate error")
          )
        }
      }
    }

    // When & Then
    await store.send(.view(.connectTapped(device))) {
      $0.connectedDevice = device
      $0.isLogging = true
    }

    let expectedError = "[오류] 로그 스트림 실패: 명령이 비정상 종료되었습니다. 종료 코드: 1, predicate error"
    await store.receive(\.local.logReceived, expectedError) {
      $0.logLines = [expectedError]
    }

    await store.receive(\.local.loggingStopped) {
      $0.isLogging = false
    }
  }

  @Test("Android 로그 화면을 열면 실행 중인 기기와 패키지의 로그를 수집한다")
  func openingAndroidLogsStartsLoggingForRunningApp() async {
    // Given
    let start = LockIsolated<(serial: String, packageName: String)?>(nil)
    let (stream, continuation) = AsyncThrowingStream<String, Error>.makeStream()
    let store = TestStore(initialState: makeStateWithAndroidRunningApp()) {
      DeviceLoggingFeature().body
    } withDependencies: {
      $0[SimulatorClient.self].requestDevices = {
        .init(bootedDevices: [], shutdownGroups: [])
      }
      $0[EmulatorClient.self].startLogging = { serial, packageName in
        start.setValue((serial, packageName))
        return stream
      }
    }

    // When & Then
    await store.send(.view(.onAppear)) {
      $0.isViewVisible = true
      $0.isLogging = true
    }

    await store.receive(\.local.reload)
    await store.receive(\.local.setDevices, [])
    continuation.yield("Android 첫 로그")
    continuation.finish()
    await store.receive(\.local.logReceived, "Android 첫 로그") {
      $0.logLines = ["Android 첫 로그"]
    }
    await store.receive(\.local.loggingStopped) {
      $0.isLogging = false
    }

    #expect(start.value?.serial == "emulator-5554")
    #expect(start.value?.packageName == "com.example.android")
  }

  @Test("에뮬레이터 로그 수신에 실패하면 오류를 표시하고 수집을 멈춘다")
  func failedEmulatorStreamShowsErrorAndStopsLogging() async {
    // Given
    let device = makeBootedSimulator()
    let store = TestStore(initialState: makeStateWithAndroidRunningApp()) {
      DeviceLoggingFeature().body
    } withDependencies: {
      $0[EmulatorClient.self].startLogging = { _, _ in
        AsyncThrowingStream { continuation in
          continuation.finish(
            throwing: EmulatorError.nonZeroExit(code: 1, description: "pid를 찾을 수 없습니다")
          )
        }
      }
    }

    // When & Then
    await store.send(.view(.connectTapped(device))) {
      $0.connectedDevice = device
      $0.isLogging = true
    }

    let expectedError = "[오류] 로그 스트림 실패: 에뮬레이터 명령이 실패했습니다. 종료 코드: 1, pid를 찾을 수 없습니다"
    await store.receive(\.local.logReceived, expectedError) {
      $0.logLines = [expectedError]
    }
    await store.receive(\.local.loggingStopped) {
      $0.isLogging = false
    }
  }

  @Test("Android 로그 화면을 닫으면 로그 수집 중지를 한 번만 요청한다")
  func leavingAndroidLogsStopsLogging() async {
    // Given
    let stopCount = LockIsolated(0)
    let store = TestStore(initialState: makeStateWithAndroidRunningApp()) {
      DeviceLoggingFeature().body
    } withDependencies: {
      $0[SimulatorClient.self].requestDevices = {
        .init(bootedDevices: [], shutdownGroups: [])
      }
      $0[SimulatorClient.self].stopLogging = {}
      $0[EmulatorClient.self].startLogging = { _, _ in
        AsyncThrowingStream { _ in }
      }
      $0[EmulatorClient.self].stopLogging = {
        stopCount.withValue { $0 += 1 }
      }
    }

    await store.send(.view(.onAppear)) {
      $0.isViewVisible = true
      $0.isLogging = true
    }
    await store.receive(\.local.reload)
    await store.receive(\.local.setDevices, [])

    // When & Then
    await store.send(.view(.onDisappear)) {
      $0.isViewVisible = false
      $0.isLogging = false
    }

    await store.finish()
    #expect(stopCount.value == 1)
  }

  @Test("로그가 500줄을 초과하면 가장 오래된 로그부터 제거한다")
  func receivingLogsKeepsLatestFiveHundredLines() async {
    // Given
    var state = DeviceLoggingFeature.State()
    state.logLines = (0..<500).map { "로그 \($0)" }
    let store = TestStore(initialState: state) {
      DeviceLoggingFeature().body
    }

    // When & Then
    await store.send(.local(.logReceived("로그 500"))) {
      $0.logLines = (1...500).map { "로그 \($0)" }
    }

    #expect(store.state.logLines.count == 500)
    #expect(store.state.logLines.first == "로그 1")
    #expect(store.state.logLines.last == "로그 500")
  }

  @Test("검색어를 지우면 검색 결과와 선택을 초기화한다")
  func clearingSearchQueryRemovesMatchesAndSelection() async {
    // Given
    let clock = TestClock()
    var initialState = DeviceLoggingFeature.State()
    initialState.logLines = ["Network connected", "request started"]
    initialState.searchInput = "request"
    initialState.searchQuery = "request"
    initialState.matchedLineIndices = [1]
    initialState.currentMatchPointer = 0
    let store = TestStore(initialState: initialState) {
      DeviceLoggingFeature().body
    } withDependencies: {
      $0.continuousClock = clock
    }

    // When & Then
    await store.send(.view(.searchQueryChanged(""))) {
      $0.searchInput = ""
    }
    await clock.advance(by: .milliseconds(300))
    await store.receive(\.local.applySearchQuery, "") {
      $0.searchQuery = ""
      $0.matchedLineIndices = []
      $0.currentMatchPointer = nil
    }
  }

  @Test(
    "검색어를 입력하면 대소문자를 구분하지 않고 마지막 일치 항목을 선택한다",
    arguments: ["abc", "ABC", "aBc"]
  )
  func searchingIgnoresCaseAndSelectsLastMatch(query: String) async {
    // Given
    let clock = TestClock()
    var initialState = DeviceLoggingFeature.State()
    initialState.logLines = ["abc-1", "other", "ABC-2", "abc-3"]
    let store = TestStore(initialState: initialState) {
      DeviceLoggingFeature().body
    } withDependencies: {
      $0.continuousClock = clock
    }

    // When & Then
    await store.send(.view(.searchQueryChanged(query))) {
      $0.searchInput = query
    }
    await clock.advance(by: .milliseconds(300))
    await store.receive(\.local.applySearchQuery, query) {
      $0.searchQuery = query
      $0.matchedLineIndices = [0, 2, 3]
      $0.currentMatchPointer = 2
    }
  }

  @Test("검색을 반복하면 위로 이동하고 첫 결과에서 마지막 결과로 돌아간다")
  func submittingSearchMovesUpAndWrapsToLastMatch() async {
    // Given
    let store = TestStore(initialState: makeStateWithSearchMatches()) {
      DeviceLoggingFeature().body
    }

    // When & Then
    await store.send(.view(.searchSubmitted)) {
      $0.currentMatchPointer = 1
      $0.searchNavigationTick = 1
    }
    await store.send(.view(.searchSubmitted)) {
      $0.currentMatchPointer = 0
      $0.searchNavigationTick = 2
    }
    await store.send(.view(.searchSubmitted)) {
      $0.currentMatchPointer = 2
      $0.searchNavigationTick = 3
    }
  }

  @Test("이전 결과를 누르면 아래로 이동하고 마지막 결과에서 첫 결과로 돌아간다")
  func selectingPreviousMatchMovesDownAndWrapsToFirstMatch() async {
    // Given
    let store = TestStore(initialState: makeStateWithSearchMatches()) {
      DeviceLoggingFeature().body
    }

    // When & Then
    await store.send(.view(.searchPreviousTapped)) {
      $0.currentMatchPointer = 0
      $0.searchNavigationTick = 1
    }
    await store.send(.view(.searchPreviousTapped)) {
      $0.currentMatchPointer = 1
      $0.searchNavigationTick = 2
    }
    await store.send(.view(.searchPreviousTapped)) {
      $0.currentMatchPointer = 2
      $0.searchNavigationTick = 3
    }
  }

  @Test("검색 결과가 하나여도 검색을 반복하면 해당 위치로 다시 이동한다")
  func submittingSearchWithSingleMatchRepeatsNavigation() async {
    // Given
    var initialState = DeviceLoggingFeature.State()
    initialState.logLines = ["only", "other"]
    initialState.searchInput = "only"
    initialState.searchQuery = "only"
    initialState.matchedLineIndices = [0]
    initialState.currentMatchPointer = 0
    let store = TestStore(initialState: initialState) {
      DeviceLoggingFeature().body
    }

    // When & Then
    await store.send(.view(.searchSubmitted)) {
      $0.currentMatchPointer = 0
      $0.searchNavigationTick = 1
    }
  }

  @Test("로그를 지워도 수집 상태와 검색어를 유지한다")
  func clearingLogsPreservesStreamingAndSearchQuery() async {
    // Given
    var initialState = DeviceLoggingFeature.State()
    initialState.logLines = ["A", "B"]
    initialState.searchInput = "A"
    initialState.searchQuery = "A"
    initialState.matchedLineIndices = [0]
    initialState.currentMatchPointer = 0
    initialState.isLogging = true
    initialState.isPaused = false
    let store = TestStore(initialState: initialState) {
      DeviceLoggingFeature().body
    }

    // When & Then
    await store.send(.view(.clearTapped)) {
      $0.logLines = []
      $0.matchedLineIndices = []
      $0.currentMatchPointer = nil
    }

    #expect(store.state.isLogging)
    #expect(!store.state.isPaused)
    #expect(store.state.searchQuery == "A")
  }

  @Test("검색 중 새 로그가 도착하면 일치하는 로그만 검색 결과에 추가한다")
  func receivingLogsUpdatesActiveSearchMatches() async {
    // Given
    var initialState = DeviceLoggingFeature.State()
    initialState.searchInput = "error"
    initialState.searchQuery = "error"
    let store = TestStore(initialState: initialState) {
      DeviceLoggingFeature().body
    }

    // When & Then
    await store.send(.local(.logReceived("network started"))) {
      $0.logLines = ["network started"]
      $0.matchedLineIndices = []
      $0.currentMatchPointer = nil
    }
    await store.send(.local(.logReceived("ERROR timeout"))) {
      $0.logLines = ["network started", "ERROR timeout"]
      $0.matchedLineIndices = [1]
      $0.currentMatchPointer = 0
    }
  }

  @Test("오래된 로그를 제거하면 줄 번호를 조정해 선택한 검색 결과를 유지한다")
  func trimmingOldLogsPreservesSelectedMatch() async {
    // Given
    var initialState = DeviceLoggingFeature.State()
    initialState.logLines = (0..<499).map { "로그 \($0)" } + ["target-log"]
    initialState.searchInput = "target"
    initialState.searchQuery = "target"
    initialState.matchedLineIndices = [499]
    initialState.currentMatchPointer = 0
    let store = TestStore(initialState: initialState) {
      DeviceLoggingFeature().body
    }

    // When & Then
    await store.send(.local(.logReceived("새 로그"))) {
      $0.logLines.removeFirst()
      $0.logLines.append("새 로그")
      $0.matchedLineIndices = [498]
    }

    #expect(store.state.logLines.count == 500)
    #expect(store.state.logLines.last == "새 로그")
    #expect(store.state.matchedLineIndices == [498])
    #expect(store.state.currentMatchPointer == 0)
  }
}

private extension DeviceLoggingFeatureTests {
  func makeStateWithSearchMatches() -> DeviceLoggingFeature.State {
    var initialState = DeviceLoggingFeature.State()
    initialState.logLines = ["abc-1", "other", "abc-2", "abc-3"]
    initialState.searchInput = "abc"
    initialState.searchQuery = "abc"
    initialState.matchedLineIndices = [0, 2, 3]
    initialState.currentMatchPointer = 2
    return initialState
  }

  func makeStateWithIOSRunningApp() -> DeviceLoggingFeature.State {
    let state = DeviceLoggingFeature.State()
    state.$runningApp = Shared(
      value: .init(
        platform: .ios,
        bundleId: "com.example.demo",
        processName: "DemoApp",
        displayName: "Demo",
        deviceId: "DEVICE-UDID"
      )
    )
    return state
  }

  func makeStateWithAndroidRunningApp() -> DeviceLoggingFeature.State {
    let state = DeviceLoggingFeature.State()
    state.$runningApp = Shared(
      value: .init(
        platform: .android,
        bundleId: "com.example.android",
        processName: "com.example.android",
        displayName: "AndroidDemo",
        deviceId: "emulator-5554"
      )
    )
    return state
  }

  func makeBootedSimulator() -> SimulatorDevice {
    SimulatorDevice(
      udid: "DEVICE-UDID",
      name: "iPhone 16",
      os: "18.2",
      state: .booted,
      isAvailable: true
    )
  }
}

extension DeviceLoggingFeatureTests {
  @Test("동일 앱의 다른 빌드를 실행해도 이전 로그와 수집 취소 상태를 초기화한다")
  func newLaunchResetsPausedSession() async {
    // Given
    var initial = makeStateWithIOSRunningApp()
    initial.isPaused = true
    initial.logLines = ["이전 실행"]
    initial.searchInput = "검색"
    let store = TestStore(initialState: initial) {
      DeviceLoggingFeature().body
    }

    // When & Then
    await store.send(.appLaunched) {
      $0.isPaused = false
      $0.logLines = []
      $0.searchInput = ""
    }
    #expect(store.state.runningApp == initial.runningApp)
  }
}
