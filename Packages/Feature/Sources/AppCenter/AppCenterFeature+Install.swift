import EmulatorClient
import FeatureCore
import Foundation
import SimulatorClient

extension AppCenterFeature {
  func install(_ original: AppBundle, device: AppLibrary.Device) -> Effect<Action> {
    .run { send in
      var bundle: AppBundle
      do {
        bundle = try await checkedBundle(original)
        await send(.local(.sourceChecked(bundle)))
      } catch {
        await send(.local(.sourceFailed(error.localizedDescription)))
        return
      }

      var step = "기기 준비"
      do {
        let deviceID: String
        switch bundle.platform {
        case .ios:
          guard try await simulator.requestDevices().available.contains(where: { $0.udid == device.id }) else {
            await send(.local(.deviceMissing))
            return
          }
          try await simulator.prepareDevice(udid: device.id)
          deviceID = device.id

        case .android:
          guard let serial = try await clock.prepareEmulator(avdName: device.id, emulator: emulator) else {
            await send(.local(.deviceMissing))
            return
          }
          deviceID = serial
        }

        // 부팅을 기다리는 동안 같은 경로에 새 빌드가 생성될 수 있다.
        do {
          let latest = try await checkedBundle(bundle)
          if latest != bundle {
            bundle = latest
            await send(.local(.sourceChecked(latest)))
          }
        } catch {
          await send(.local(.sourceFailed(error.localizedDescription)))
          return
        }
        step = "설치"
        await send(.local(.stageChanged(.installing)))
        switch bundle.platform {
        case .ios:
          try await simulator.installApp(udid: deviceID, appPath: bundle.url.path)
        case .android:
          try await emulator.installAPK(deviceID, bundle.url.path)
        }

        step = "실행"
        await send(.local(.stageChanged(.launching)))
        switch bundle.platform {
        case .ios:
          _ = try await simulator.launchApp(deviceID, bundle.id, [], .init())
        case .android:
          try await emulator.launchApp(deviceID, bundle.id)
        }
        let running = RunningApp(
          platform: bundle.platform,
          bundleId: bundle.id,
          processName: bundle.platform == .ios ? bundle.executableName : bundle.id,
          displayName: bundle.name,
          deviceId: deviceID
        )
        await send(.local(.launched(running, device)))
      } catch {
        await send(.local(.stageChanged(.failed("\(step) 실패 · \(error.localizedDescription)"))))
      }
    }
  }
}

private struct BootTimeout: LocalizedError {
  var errorDescription: String? { "180초 안에 부팅되지 않았습니다. 다시 시도해 주세요." }
}

private extension Clock where Duration == Swift.Duration {
  func prepareEmulator(avdName: String, emulator: EmulatorClient) async throws -> String? {
    let initial = try await emulator.requestDevices()
    guard let target = initial.selectable.first(where: { $0.avdName == avdName }) else {
      return nil
    }
    let deadline = now.advanced(by: .seconds(180))
    if !target.state.isBooted {
      try await emulator.bootDevice(avdName)
    }
    var devices = initial
    while now < deadline {
      if
        let current = devices.bootedDevices.first(where: { $0.avdName == avdName }),
        try await emulator.isBootCompleted(current.serial)
      {
        return current.serial
      }
      try await sleep(until: min(now.advanced(by: .seconds(2)), deadline), tolerance: nil)
      if now >= deadline {
        break
      }
      devices = try await emulator.requestDevices()
    }
    throw BootTimeout()
  }
}
