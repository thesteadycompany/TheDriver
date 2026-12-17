import ClientCore
import DependenciesMacros
import Foundation

@DependencyClient
public struct AppLibraryClient: Sendable {
  public var load: @Sendable () throws -> AppLibrary
  public var save: @Sendable (AppLibrary) throws -> Void
  public var reveal: @MainActor @Sendable (URL) -> Void
}
