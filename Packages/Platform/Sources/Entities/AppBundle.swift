import Foundation

public struct AppBundle: Codable, Equatable, Identifiable, Sendable {
  /// Bundle ID
  public let id: String
  public let platform: AppPlatform
  public let name: String
  public let executableName: String
  public let url: URL
  public let version: String?
  public let buildNumber: String?
  public let iconData: Data?
  public let sourceStamp: String?
  
  public init(
    id: String,
    platform: AppPlatform,
    name: String,
    executableName: String,
    url: URL,
    version: String? = nil,
    buildNumber: String? = nil,
    iconData: Data? = nil,
    sourceStamp: String? = nil
  ) {
    self.id = id
    self.platform = platform
    self.name = name
    self.executableName = executableName
    self.url = url
    self.version = version
    self.buildNumber = buildNumber
    self.iconData = iconData
    self.sourceStamp = sourceStamp
  }
}
