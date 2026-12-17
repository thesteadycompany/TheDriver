import Foundation

public struct AppLibrary: Codable, Equatable, Sendable {
  public var entries: [Entry] = []
  public var devices: [String: Device] = [:]

  public init() {}

  public struct Device: Codable, Equatable, Sendable {
    /// iOS는 UDID, Android는 재부팅해도 유지되는 AVD 이름
    public let id: String
    public let name: String

    public init(id: String, name: String) {
      self.id = id
      self.name = name
    }
  }

  public struct Launch: Codable, Equatable, Sendable {
    public let date: Date
    public let version: String?
    public let buildNumber: String?
    public let device: Device

    public init(date: Date, bundle: AppBundle, device: Device) {
      self.date = date
      self.version = bundle.version
      self.buildNumber = bundle.buildNumber
      self.device = device
    }
  }

  public struct Entry: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public var bundle: AppBundle
    public var isFavorite = false
    public private(set) var history: [Launch] = []

    public init(id: UUID, bundle: AppBundle) {
      self.id = id
      self.bundle = bundle
    }

    public mutating func recordLaunch(at date: Date, on device: Device) {
      history.insert(Launch(date: date, bundle: bundle, device: device), at: 0)
      history = Array(history.prefix(10))
    }
  }

  /// entries는 최근 등록순을 유지한다.
  public var sortedEntries: [Entry] {
    entries.sorted { left, right in
      if left.isFavorite != right.isFavorite {
        return left.isFavorite
      }
      return (left.history.first?.date ?? .distantPast) > (right.history.first?.date ?? .distantPast)
    }
  }
}

extension AppBundle {
  public var deviceKey: String { "\(platform.rawValue):\(id)" }
}
