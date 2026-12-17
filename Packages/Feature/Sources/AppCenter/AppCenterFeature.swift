import AndroidDevicePicker
import AppBundleClient
import AppLibraryClient
import DevicePicker
import EmulatorClient
import FeatureCore
import Foundation
import SimulatorClient
import Toast

@Reducer
public struct AppCenterFeature: Sendable {
  @ObservableState
  public struct State: Equatable {
    @Presents var devicePicker: DevicePickerFeature.State?
    @Presents var androidDevicePicker: AndroidDevicePickerFeature.State?
    @Shared(.runningApp) var runningApp: RunningApp?
    var library = AppLibrary()
    var isLoaded = false
    var storageError: String?
    var isReadingFiles = false
    var fileErrors: [UUID: String] = [:]
    var missingDevices: Set<String> = []
    var isFileImporterPresented = false
    var replacingID: UUID?
    var progress: Progress?
    var lastLaunchedID: UUID?

    var isBusy: Bool { isReadingFiles || progress?.stage.isActive == true }

    public init() {}
  }

  public struct Progress: Equatable, Sendable {
    let id: UUID
    var stage: Stage

    public enum Stage: Equatable, Sendable {
      case preparing
      case installing
      case launching
      case failed(String)
      case completed

      var isActive: Bool {
        switch self {
        case .preparing, .installing, .launching:
          true
        case .failed, .completed:
          false
        }
      }

      var title: String {
        switch self {
        case .preparing:
          "기기 준비 중"
        case .installing:
          "설치 중"
        case .launching:
          "실행 중"
        case let .failed(reason):
          reason
        case .completed:
          "실행 완료"
        }
      }
    }
  }

  @CasePathable
  public enum Action: BindableAction, ViewAction {
    case binding(BindingAction<State>)
    case child(Child)
    case delegate(Delegate)
    case local(Local)
    case view(View)

    @CasePathable
    public enum Child {
      case androidDevicePicker(PresentationAction<AndroidDevicePickerFeature.Action>)
      case devicePicker(PresentationAction<DevicePickerFeature.Action>)
    }

    @CasePathable
    public enum Delegate {
      case appLaunched
      case showLogs
    }

    @CasePathable
    public enum Local {
      case imported([AppBundle], replacing: UUID?, failures: [String])
      case refreshed([UUID: AppBundle], errors: [UUID: String], missingDevices: Set<String>)
      case sourceChecked(AppBundle)
      case sourceFailed(String)
      case stageChanged(Progress.Stage)
      case deviceMissing
      case launched(RunningApp, AppLibrary.Device)
    }

    @CasePathable
    public enum View {
      case refresh
      case retryStorage
      case deviceTapped(UUID)
      case filesSelected(Result<[URL], Error>)
      case favoriteTapped(UUID)
      case installTapped(UUID)
      case logsTapped
      case removeTapped(UUID)
      case replaceTapped(UUID)
      case revealTapped(UUID)
      case uploadTapped
    }
  }

  @Dependency(AppBundleClient.self) var files
  @Dependency(AppLibraryClient.self) var storage
  @Dependency(EmulatorClient.self) var emulator
  @Dependency(SimulatorClient.self) var simulator
  @Dependency(ToastClient.self) var toast
  @Dependency(\.uuid) var uuid
  @Dependency(\.date.now) var now
  @Dependency(\.continuousClock) var clock

  public init() {}

  public var body: some ReducerOf<Self> {
    BindingReducer()
    Reduce { state, action in
      switch action {
      case .binding, .delegate:
        return .none
      case let .child(action):
        return child(&state, action)
      case let .local(action):
        return local(&state, action)
      case let .view(action):
        return view(&state, action)
      }
    }
    .ifLet(\.$devicePicker, action: \.child.devicePicker) {
      DevicePickerFeature()
    }
    .ifLet(\.$androidDevicePicker, action: \.child.androidDevicePicker) {
      AndroidDevicePickerFeature()
    }
  }

  private func child(_ state: inout State, _ action: Action.Child) -> Effect<Action> {
    let key: String
    let selected: AppLibrary.Device
    switch action {
    case let .androidDevicePicker(.presented(.delegate(.saveTapped(bundle, device)))):
      key = bundle.deviceKey
      selected = .init(id: device.avdName, name: device.displayName)
      state.androidDevicePicker = nil

    case let .devicePicker(.presented(.delegate(.saveTapped(bundle, device)))):
      key = bundle.deviceKey
      selected = .init(id: device.udid, name: device.name)
      state.devicePicker = nil

    default:
      return .none
    }
    guard !state.isBusy else {
      return .none
    }
    if
      let progress = state.progress,
      state.library.entries.contains(where: { $0.id == progress.id && $0.bundle.deviceKey == key }),
      state.library.devices[key] != selected
    {
      state.progress = nil
    }
    state.library.devices[key] = selected
    state.missingDevices.remove(key)
    save(&state)
    return .none
  }

  private func view(_ state: inout State, _ action: Action.View) -> Effect<Action> {
    guard !state.isBusy else {
      return .none
    }
    switch action {
    case .refresh:
      guard
        !state.isFileImporterPresented,
        state.devicePicker == nil,
        state.androidDevicePicker == nil
      else {
        return .none
      }
      return refresh(&state)

    case .retryStorage:
      guard state.isLoaded else {
        return refresh(&state)
      }
      save(&state)

    case .uploadTapped:
      state.replacingID = nil
      state.isFileImporterPresented = true

    case let .replaceTapped(id):
      state.replacingID = id
      state.isFileImporterPresented = true

    case let .filesSelected(result):
      let target = state.replacingID
      state.replacingID = nil
      state.isFileImporterPresented = false
      switch result {
      case let .success(urls):
        guard !urls.isEmpty, state.isLoaded else {
          return .none
        }
        state.isReadingFiles = true
        return importFiles(urls, replacing: target)

      case let .failure(error):
        if (error as? CocoaError)?.code != .userCancelled {
          toast.showError(error)
        }
      }

    case let .deviceTapped(id):
      guard let bundle = state.library.entries.first(where: { $0.id == id })?.bundle else {
        return .none
      }
      let device = state.library.devices[bundle.deviceKey]
      switch bundle.platform {
      case .ios:
        state.devicePicker = .init(appBundle: bundle, selectedID: device?.id)
      case .android:
        state.androidDevicePicker = .init(appBundle: bundle, selectedID: device?.id)
      }

    case let .favoriteTapped(id):
      guard let index = state.library.entries.firstIndex(where: { $0.id == id }) else {
        return .none
      }
      state.library.entries[index].isFavorite.toggle()
      save(&state)

    case let .removeTapped(id):
      state.library.entries.removeAll { $0.id == id }
      state.fileErrors[id] = nil
      if state.progress?.id == id {
        state.progress = nil
      }
      if state.lastLaunchedID == id {
        state.lastLaunchedID = nil
      }
      save(&state)

    case let .revealTapped(id):
      guard let entry = state.library.entries.first(where: { $0.id == id }) else {
        return .none
      }
      return .run { _ in
        await storage.reveal(entry.bundle.url)
      }

    case let .installTapped(id):
      guard let entry = state.library.entries.first(where: { $0.id == id }) else {
        return .none
      }
      guard let device = state.library.devices[entry.bundle.deviceKey] else {
        toast.showWarning("기기를 먼저 선택해 주세요.")
        return .none
      }
      state.progress = .init(id: id, stage: .preparing)
      return install(entry.bundle, device: device)

    case .logsTapped:
      return .send(.delegate(.showLogs))
    }
    return .none
  }

  private func local(_ state: inout State, _ action: Action.Local) -> Effect<Action> {
    switch action {
    case let .imported(bundles, target, failures):
      state.isReadingFiles = false
      var errors = failures
      for bundle in bundles {
        do {
          try register(bundle, replacing: target, in: &state)
        } catch {
          errors.append(error.localizedDescription)
        }
      }
      if !bundles.isEmpty {
        save(&state)
      }
      if !errors.isEmpty {
        toast.showWarning(errors.joined(separator: "\n"))
      }

    case let .refreshed(updated, errors, missing):
      state.isReadingFiles = false
      state.fileErrors = errors
      state.missingDevices = missing
      if let id = state.progress?.id, updated[id] != nil || errors[id] != nil {
        state.progress = nil
        if state.lastLaunchedID == id {
          state.lastLaunchedID = nil
        }
      }
      for index in state.library.entries.indices {
        let id = state.library.entries[index].id
        if let bundle = updated[id] {
          state.library.entries[index].bundle = bundle
        }
      }
      if !updated.isEmpty {
        save(&state)
        toast.showPlain("변경된 빌드 \(updated.count)개를 갱신했습니다.")
      }

    case let .sourceChecked(bundle):
      guard
        let id = state.progress?.id,
        let index = state.library.entries.firstIndex(where: { $0.id == id })
      else {
        return .none
      }
      state.fileErrors[id] = nil
      if state.library.entries[index].bundle != bundle {
        state.library.entries[index].bundle = bundle
        save(&state)
        toast.showPlain("변경된 원본으로 설치합니다.")
      }

    case let .sourceFailed(message):
      if let id = state.progress?.id {
        state.fileErrors[id] = message
      }
      state.progress = nil

    case .deviceMissing:
      if let entry = state.library.entries.first(where: { $0.id == state.progress?.id }) {
        state.missingDevices.insert(entry.bundle.deviceKey)
      }
      state.progress = nil

    case let .stageChanged(stage):
      state.progress?.stage = stage

    case let .launched(running, device):
      guard
        let id = state.progress?.id,
        let index = state.library.entries.firstIndex(where: { $0.id == id })
      else {
        return .none
      }
      state.library.entries[index].recordLaunch(at: now, on: device)
      state.progress?.stage = .completed
      state.lastLaunchedID = id
      state.$runningApp.withLock { $0 = running }
      save(&state)
      return .send(.delegate(.appLaunched))
    }
    return .none
  }

  private func save(_ state: inout State) {
    do {
      try storage.save(state.library)
      state.storageError = nil
    } catch {
      state.storageError = "변경 사항을 저장하지 못했습니다. \(error.localizedDescription)"
    }
  }
}
