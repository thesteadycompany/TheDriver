import Entities
import Testing

@testable import EmulatorClient

@Suite("Android 에뮬레이터")
struct EmulatorClientTests {
  @Test("ADB 기기 목록에서 데몬 메시지를 제외하고 기기별 연결 상태를 구분한다")
  func parsingADBDevicesIgnoresDaemonMessagesAndMapsDeviceStates() throws {
    // Given
    let output = """
    List of devices attached
    * daemon not running; starting now at tcp:5037
    * daemon started successfully
    emulator-5554 device product:sdk_gphone64_arm64 model:sdk_gphone64_arm64 device:emu64a transport_id:1
    emulator-5556 offline transport_id:2
    """

    // When
    let devices = ADBDevicesParser().parse(output)

    // Then
    try #require(devices.count == 2)
    #expect(devices[0].serial == "emulator-5554")
    #expect(devices[0].state == .booted)
    #expect(devices[1].serial == "emulator-5556")
    #expect(devices[1].state == .shutdown)
  }

  @Test("AVD 목록을 읽으면 출력 순서대로 기기 이름을 반환한다")
  func parsingAVDListPreservesDeviceOrder() {
    // Given
    let output = """
    Pixel_8_API_34
    Small_Phone_API_35
    """

    // When
    let names = AVDListParser().parse(output)

    // Then
    #expect(names == ["Pixel_8_API_34", "Small_Phone_API_35"])
  }

  @Test("에뮬레이터 명령에 맞는 실행 파일과 인자를 구성한다", arguments: commandCases)
  private func commandBuildsExpectedInvocation(testCase: CommandCase) {
    // When
    let executable = testCase.command.executableName
    let arguments = testCase.command.arguments

    // Then
    #expect(executable == testCase.executable)
    #expect(arguments == testCase.arguments)
  }

  @Test(
    "실행 중인 기기 이름을 조회하면 줄바꿈 뒤의 OK 응답을 제외한다",
    arguments: [
      ("Medium_Phone_API_36.1\nOK", "Medium_Phone_API_36.1"),
      ("Pixel_4a\rOK\r\n", "Pixel_4a"),
      ("Pixel_4a\r\nOK\r\n", "Pixel_4a"),
    ]
  )
  func parsingRunningAVDNameIgnoresOKResponse(output: String, expected: String) {
    // When
    let name = parseRunningAVDName(output)

    // Then
    #expect(name == expected)
  }

  @Test("유효한 기기 이름이 없으면 nil을 반환한다", arguments: ["", "\n", "OK\n", "adb: error"])
  func parsingInvalidAVDNameReturnsNil(output: String) {
    // When
    let name = parseRunningAVDName(output)

    // Then
    #expect(name == nil)
  }

  @Test("실행 중인 기기는 종료된 기기 목록에서 제외하고 나머지는 유지한다")
  func removingBootedDuplicatesKeepsOtherDevices() {
    // Given
    let booted = makeBootedDevice(name: "Medium_Phone_API_36.1")
    let duplicate = makeShutdownDevice(name: "Medium_Phone_API_36.1")
    let other = makeShutdownDevice(name: "Pixel_4a")

    // When
    let result = removeBootedDuplicates(booted: [booted], shutdown: [duplicate, other])

    // Then
    #expect(result == [other])
  }

  @Test("기기 이름 뒤에 OK 응답이 붙어 있어도 중복 기기를 제거한다")
  func removingBootedDuplicatesIgnoresOKResponse() {
    // Given
    let booted = makeBootedDevice(name: "Pixel_4a\rOK")
    let shutdown = makeShutdownDevice(name: "Pixel_4a")

    // When
    let result = removeBootedDuplicates(booted: [booted], shutdown: [shutdown])

    // Then
    #expect(result.isEmpty)
  }

  @Test("실행 중인 기기를 필터링할 때 별도 줄의 OK 응답을 무시한다", arguments: ["\r", "\n", "\r\n"])
  func filteringBootedDevicesIgnoresSeparateOKResponse(separator: String) {
    // Given
    let device = makeBootedDevice(name: "Pixel_4a\(separator)OK\r\n")

    // When
    let result = filterBootedDevices([device], with: ["Pixel_4a"])

    // Then
    #expect(result == [device])
  }

  @Test("OK가 기기 이름의 일부이면 중복 기기로 제거하지 않는다")
  func removingBootedDuplicatesPreservesOKInDeviceName() {
    // Given
    let booted = makeBootedDevice(name: "Pixel_4a\rOK")
    let shutdown = makeShutdownDevice(name: "Pixel_4aOK")

    // When
    let result = removeBootedDuplicates(booted: [booted], shutdown: [shutdown])

    // Then
    #expect(result == [shutdown])
  }

  @Test("AVD 목록에 없는 모델 이름은 실행 중인 기기에서 제외한다")
  func filteringBootedDevicesExcludesUnknownModels() {
    // Given
    let unknown = makeBootedDevice(name: "sdk_gphone64_arm64")
    let known = makeBootedDevice(name: "Pixel_4a", serial: "emulator-5556")
    let avdNames = ["Pixel_4a", "Medium_Phone_API_36.1"]

    // When
    let result = filterBootedDevices([unknown, known], with: avdNames)

    // Then
    #expect(result == [known])
  }

  @Test("AVD 목록이 비어 있으면 실행 중인 모든 기기를 유지한다")
  func filteringWithEmptyAVDListKeepsAllBootedDevices() {
    // Given
    let booted = [makeBootedDevice(name: "sdk_gphone64_arm64")]

    // When
    let result = filterBootedDevices(booted, with: [])

    // Then
    #expect(result == booted)
  }
}

private extension EmulatorClientTests {
  func makeBootedDevice(name: String, serial: String = "emulator-5554") -> EmulatorDevice {
    EmulatorDevice(serial: serial, name: name, state: .booted)
  }

  func makeShutdownDevice(name: String) -> EmulatorDevice {
    EmulatorDevice(serial: "avd:\(name)", name: name, state: .shutdown)
  }

  struct CommandCase: Sendable {
    let command: EmulatorCommand
    let executable: String
    let arguments: [String]
  }

  static let commandCases: [CommandCase] = [
    .init(
      command: .installAPK(serial: "emu-1", apkPath: "/tmp/app.apk"),
      executable: "adb",
      arguments: ["-s", "emu-1", "install", "-r", "/tmp/app.apk"]
    ),
    .init(
      command: .bootCompleted(serial: "emu-1"),
      executable: "adb",
      arguments: ["-s", "emu-1", "shell", "getprop", "sys.boot_completed"]
    ),
    .init(
      command: .resolveActivity(serial: "emu-1", packageName: "com.example.app"),
      executable: "adb",
      arguments: ["-s", "emu-1", "shell", "cmd", "package", "resolve-activity", "--brief", "com.example.app"]
    ),
    .init(
      command: .launchApp(serial: "emu-1", component: "com.example.app/.Main"),
      executable: "adb",
      arguments: ["-s", "emu-1", "shell", "am", "start", "-W", "-n", "'com.example.app/.Main'"]
    ),
    .init(
      command: .bootDevice(avdName: "Pixel_8_API_34"),
      executable: "emulator",
      arguments: ["-avd", "Pixel_8_API_34"]
    ),
    .init(
      command: .shutdownDevice(serial: "emulator-5554"),
      executable: "adb",
      arguments: ["-s", "emulator-5554", "emu", "kill"]
    ),
    .init(
      command: .resolvePID(serial: "emulator-5554", packageName: "com.example.app"),
      executable: "adb",
      arguments: ["-s", "emulator-5554", "shell", "pidof", "com.example.app"]
    ),
    .init(
      command: .streamLogs(serial: "emulator-5554", pid: "12345"),
      executable: "adb",
      arguments: ["-s", "emulator-5554", "logcat", "--pid=12345", "-v", "threadtime"]
    ),
  ]
}

extension EmulatorClientTests {
  @Test("런처 조회 결과에서 선택한 앱에 속한 액티비티만 반환한다", arguments: [
    ("priority=0\ncom.example/.Main\n", "com.example/.Main" as String?),
    ("org.other/.Main", nil),
    ("No activity found", nil),
    ("com.example/.Main;exit", nil),
  ])
  func resolvingActivityValidatesPackage(output: String, expected: String?) {
    // When
    let result = parseLauncherActivity(output, packageName: "com.example")

    // Then
    #expect(result == expected)
  }
}
