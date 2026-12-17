import DependenciesMacros
import Entities
import Foundation

@DependencyClient
public struct EmulatorClient: Sendable {
  public var requestDevices: @Sendable () async throws -> Devices = {
    .init(bootedDevices: [], shutdownDevices: [])
  }

  public var bootDevice: @Sendable (_ avdName: String) async throws -> Void = { _ in }
  public var shutdownDevice: @Sendable (_ serial: String) async throws -> Void = { _ in }
  public var isBootCompleted: @Sendable (_ serial: String) async throws -> Bool
  public var installAPK: @Sendable (_ serial: String, _ apkPath: String) async throws -> Void = { _, _ in }
  public var launchApp: @Sendable (_ serial: String, _ packageName: String) async throws -> Void = { _, _ in }
  public var startLogging: @Sendable (
    _ serial: String,
    _ packageName: String
  ) async throws -> AsyncThrowingStream<String, Error> = { _, _ in
    AsyncThrowingStream { _ in }
  }

  public var stopLogging: @Sendable () async -> Void = {}
}

extension EmulatorClient {
  public struct Devices: Equatable, Sendable {
    public let bootedDevices: [EmulatorDevice]
    public let shutdownDevices: [EmulatorDevice]

    public init(
      bootedDevices: [EmulatorDevice],
      shutdownDevices: [EmulatorDevice]
    ) {
      self.bootedDevices = bootedDevices
      self.shutdownDevices = shutdownDevices
    }
  }
}

extension EmulatorClient.Devices {
  public var selectable: [EmulatorDevice] {
    // adb의 offline 행은 AVD 이름을 알 수 없어 부팅 대상으로 쓸 수 없다.
    bootedDevices + shutdownDevices.filter { $0.serial.hasPrefix("avd:") }
  }
}
