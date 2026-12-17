import Dependencies
import Entities
import Foundation

extension AppBundleClient: DependencyKey {
  public static let liveValue = AppBundleClient(
    appBundle: { try await analyze($0.standardizedFileURL) },
    refresh: { previous in
      try await analyze(previous.url, previous: previous)
    }
  )
}

@concurrent
private func analyze(_ url: URL, previous: AppBundle? = nil) async throws -> AppBundle {
  guard url.isFileURL, FileManager.default.fileExists(atPath: url.path) else {
    throw AppBundleError.missingFile
  }
  switch url.pathExtension.lowercased() {
  case "app":
    let infoURL = url.appendingPathComponent("Info.plist")
    // 같은 경로에 덮어쓴 빌드도 다시 읽도록 Bundle 캐시를 거치지 않는다.
    let data = try Data(contentsOf: infoURL)
    guard
      let info = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
      let id = info["CFBundleIdentifier"] as? String,
      !id.isEmpty,
      let executable = info["CFBundleExecutable"] as? String,
      !executable.isEmpty,
      !executable.contains("/")
    else {
      throw AppBundleError.notSupportedFormat
    }
    let stamp = try [url, infoURL, url.appendingPathComponent(executable)]
      .map(fileStamp).joined(separator: "|")
    func string(_ key: String) -> String? {
      guard let value = info[key] as? String, !value.isEmpty else {
        return nil
      }
      return value
    }
    return AppBundle(
      id: id,
      platform: .ios,
      name: string("CFBundleDisplayName") ?? string("CFBundleName") ?? url.deletingPathExtension().lastPathComponent,
      executableName: executable,
      url: url,
      version: string("CFBundleShortVersionString"),
      buildNumber: string("CFBundleVersion"),
      sourceStamp: stamp
    )

  case "apk":
    let stamp = try fileStamp(url)
    if let previous, previous.sourceStamp == stamp {
      return previous
    }
    return try APKMetadataExtractor.bundle(url, stamp: stamp)

  default:
    throw AppBundleError.notSupportedFormat
  }
}

private func fileStamp(_ url: URL) throws -> String {
  let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
  let date = (attributes[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
  let size = attributes[.size] as? NSNumber ?? 0
  let inode = attributes[.systemFileNumber] as? NSNumber ?? 0
  return "\(date)-\(size)-\(inode)"
}
