import Entities
import Foundation

enum APKMetadataExtractor {
  static func bundle(_ url: URL, stamp: String) throws -> AppBundle {
    let output = resolveAAPTExecutableURL().flatMap { text($0, ["dump", "badging", url.path]) }
    let analyzer = resolveAPKAnalyzerExecutableURL()
    func manifest(_ key: String) -> String? {
      guard let analyzer, let value = text(analyzer, ["manifest", key, url.path]) else {
        return nil
      }
      return parseAPKAnalyzerPackageName(value)
    }
    guard
      let id = output.flatMap(parseAAPTPackageName) ?? manifest("application-id"),
      !id.isEmpty
    else {
      throw AppBundleError.invalidAPK
    }
    let metadata = APKMetadata(output ?? "")
    return AppBundle(
      id: id,
      platform: .android,
      name: metadata.name ?? url.deletingPathExtension().lastPathComponent,
      executableName: "",
      url: url,
      version: metadata.version ?? manifest("version-name"),
      buildNumber: metadata.buildNumber ?? manifest("version-code"),
      iconData: metadata.icon.flatMap { icon(url, path: $0) },
      sourceStamp: stamp
    )
  }

  private static func icon(_ url: URL, path: String) -> Data? {
    guard
      path.hasPrefix("res/"),
      !path.contains(".."),
      !path.contains(where: { "*?[]".contains($0) })
    else {
      return nil
    }
    return run(URL(fileURLWithPath: "/usr/bin/unzip"), ["-p", url.path, path], limit: 128 * 1024)
  }

  private static func text(_ tool: URL, _ arguments: [String]) -> String? {
    run(tool, arguments, limit: 4 * 1024 * 1024).flatMap { String(data: $0, encoding: .utf8) }
  }

  private static func run(_ tool: URL, _ arguments: [String], limit: Int) -> Data? {
    let process = Process()
    process.executableURL = tool
    process.arguments = arguments
    let output = Pipe()
    process.standardOutput = output
    process.standardError = FileHandle.nullDevice
    do {
      try process.run()
      let handle = output.fileHandleForReading
      defer {
        try? handle.close()
      }
      var data = Data()
      while let chunk = try handle.read(upToCount: 65536), !chunk.isEmpty {
        guard data.count + chunk.count <= limit else {
          process.terminate()
          return nil
        }
        data.append(chunk)
      }
      process.waitUntilExit()
      return process.terminationStatus == 0 ? data : nil
    } catch {
      return nil
    }
  }

  private static func resolveAPKAnalyzerExecutableURL() -> URL? {
    resolveExecutableURL(
      executableName: "apkanalyzer",
      toolPathsInSDK: [
        "cmdline-tools/latest/bin/apkanalyzer",
        "cmdline-tools/bin/apkanalyzer",
        "tools/bin/apkanalyzer",
      ]
    )
  }

  private static func resolveAAPTExecutableURL() -> URL? {
    let fileManager = FileManager.default
    for root in androidSDKRoots() {
      let buildToolsDirectory = (root as NSString).appendingPathComponent("build-tools")
      guard let versions = try? fileManager.contentsOfDirectory(atPath: buildToolsDirectory) else {
        continue
      }

      for version in versions.sorted(by: >) {
        let path = (buildToolsDirectory as NSString).appendingPathComponent("\(version)/aapt")
        if fileManager.isExecutableFile(atPath: path) {
          return URL(fileURLWithPath: path)
        }
      }
    }
    return resolveExecutableURL(executableName: "aapt", toolPathsInSDK: [])
  }

  private static func resolveExecutableURL(
    executableName: String,
    toolPathsInSDK: [String]
  ) -> URL? {
    let fileManager = FileManager.default
    var candidates: [String] = []

    for root in androidSDKRoots() {
      for toolPath in toolPathsInSDK {
        candidates.append((root as NSString).appendingPathComponent(toolPath))
      }
    }

    let pathVariable = ProcessInfo.processInfo.environment["PATH"] ?? ""
    for directory in pathVariable.split(separator: ":").map(String.init) {
      candidates.append((directory as NSString).appendingPathComponent(executableName))
    }

    var seen = Set<String>()
    for path in candidates where seen.insert(path).inserted {
      if fileManager.isExecutableFile(atPath: path) {
        return URL(fileURLWithPath: path)
      }
    }
    return nil
  }

  private static func androidSDKRoots() -> [String] {
    let environment = ProcessInfo.processInfo.environment
    return [
      environment["ANDROID_SDK_ROOT"],
      environment["ANDROID_HOME"],
      NSHomeDirectory().appending("/Library/Android/sdk"),
    ]
    .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
    .filter { $0.isEmpty == false }
  }
}

func parseAPKAnalyzerPackageName(_ output: String) -> String? {
  let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
  return trimmed.isEmpty ? nil : trimmed
}

func parseAAPTPackageName(_ output: String) -> String? {
  let pattern = "package: name='"
  guard let range = output.range(of: pattern) else {
    return nil
  }
  let substring = output[range.upperBound...]
  guard let closing = substring.firstIndex(of: "'") else {
    return nil
  }
  return String(substring[..<closing])
}
