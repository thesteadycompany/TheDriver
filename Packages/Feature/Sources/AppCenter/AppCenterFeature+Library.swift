import AppBundleClient
import EmulatorClient
import FeatureCore
import Foundation
import SimulatorClient

extension AppCenterFeature {
  func refresh(_ state: inout State) -> Effect<Action> {
    if !state.isLoaded {
      do {
        state.library = try storage.load()
        state.storageError = nil
        state.isLoaded = true
      } catch {
        state.storageError = "보관함을 열지 못했습니다. \(error.localizedDescription)"
        return .none
      }
    }
    let library = state.library
    guard !library.entries.isEmpty else {
      return .none
    }
    state.isReadingFiles = true
    return .run { send in
      var updated: [UUID: AppBundle] = [:]
      var errors: [UUID: String] = [:]
      var missing: Set<String> = []
      let selected = library.entries.map(\.bundle).filter { library.devices[$0.deviceKey] != nil }
      if
        selected.contains(where: { $0.platform == .ios }),
        let devices = try? await simulator.requestDevices()
      {
        let ids = Set(devices.available.map(\.udid))
        for bundle in selected where bundle.platform == .ios {
          if let device = library.devices[bundle.deviceKey], !ids.contains(device.id) {
            missing.insert(bundle.deviceKey)
          }
        }
      }
      if
        selected.contains(where: { $0.platform == .android }),
        let devices = try? await emulator.requestDevices()
      {
        let ids = Set(devices.selectable.map(\.avdName))
        for bundle in selected where bundle.platform == .android {
          if let device = library.devices[bundle.deviceKey], !ids.contains(device.id) {
            missing.insert(bundle.deviceKey)
          }
        }
      }
      for entry in library.entries {
        do {
          let bundle = try await checkedBundle(entry.bundle)
          if entry.bundle != bundle {
            updated[entry.id] = bundle
          }
        } catch {
          errors[entry.id] = error.localizedDescription
        }
      }
      await send(.local(.refreshed(updated, errors: errors, missingDevices: missing)))
    }
  }

  func checkedBundle(_ previous: AppBundle) async throws -> AppBundle {
    let bundle = try await files.refresh(previous)
    guard previous.deviceKey == bundle.deviceKey else {
      throw AppBundleError.changedIdentity
    }
    return bundle
  }

  func importFiles(_ urls: [URL], replacing target: UUID?) -> Effect<Action> {
    .run { send in
      var bundles: [AppBundle] = []
      var failures: [String] = []
      for url in urls {
        do {
          bundles.append(try await files.appBundle(url: url))
        } catch {
          failures.append("\(url.lastPathComponent) · \(error.localizedDescription)")
        }
      }
      await send(.local(.imported(bundles, replacing: target, failures: failures)))
    }
  }

  func register(_ bundle: AppBundle, replacing target: UUID?, in state: inout State) throws {
    let existing = state.library.entries.firstIndex { $0.bundle.url.path == bundle.url.path }
    if let target, let existing, state.library.entries[existing].id != target {
      throw LibraryError.duplicatePath
    }
    let index = target.flatMap { id in state.library.entries.firstIndex { $0.id == id } } ?? existing
    if let index {
      let entry = state.library.entries[index]
      guard entry.bundle.deviceKey == bundle.deviceKey else {
        throw target == nil ? LibraryError.occupiedPath : AppBundleError.changedIdentity
      }
      if entry.bundle != bundle {
        if state.progress?.id == entry.id {
          state.progress = nil
        }
        if state.lastLaunchedID == entry.id {
          state.lastLaunchedID = nil
        }
      }
      state.library.entries[index].bundle = bundle
      state.fileErrors[entry.id] = nil
    } else if target == nil {
      state.library.entries.insert(.init(id: uuid(), bundle: bundle), at: 0)
    }
  }

  private enum LibraryError: LocalizedError {
    case duplicatePath
    case occupiedPath

    var errorDescription: String? {
      switch self {
      case .duplicatePath:
        "이미 보관함에 있는 파일입니다."
      case .occupiedPath:
        "앱 식별자가 다릅니다. 이전 항목을 제거하거나 경로를 바꿔 새로 등록해 주세요."
      }
    }
  }
}
