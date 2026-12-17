import Foundation

struct APKMetadata {
  let name: String?
  let version: String?
  let buildNumber: String?
  let icon: String?

  init(_ output: String) {
    let lines = output.split(separator: "\n")
    func value(_ prefix: String, in line: Substring?) -> String? {
      guard
        let line,
        let start = line.range(of: prefix)?.upperBound,
        let end = line[start...].firstIndex(of: "'"),
        start != end
      else {
        return nil
      }
      return String(line[start..<end])
    }
    let package = lines.first { $0.hasPrefix("package:") }
    version = value("versionName='", in: package)
    buildNumber = value("versionCode='", in: package)
    name = value("application-label:'", in: lines.first { $0.hasPrefix("application-label:") })
      ?? value("label='", in: lines.first { $0.hasPrefix("application:") })
    icon = lines.reversed().compactMap { line -> String? in
      guard line.hasPrefix("application-icon-") || line.hasPrefix("application:") else {
        return nil
      }
      return value(line.hasPrefix("application:") ? "icon='" : ":'", in: line)
    }.first { $0.hasSuffix(".png") || $0.hasSuffix(".webp") }
  }
}
