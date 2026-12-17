import AppKit
import ClientCore
import Dependencies

extension AppLibraryClient: DependencyKey {
  public static let liveValue = file(
    at: URL.applicationSupportDirectory
      .appending(path: "org.thesteadycompany.TheDriver/library.json")
  )

  static func file(at url: URL) -> Self {
    Self(
      load: {
        do {
          let library = try JSONDecoder().decode(AppLibrary.self, from: Data(contentsOf: url))
          guard
            Set(library.entries.map(\.id)).count == library.entries.count,
            library.entries.allSatisfy({ $0.bundle.url.isFileURL })
          else {
            throw CocoaError(.fileReadCorruptFile)
          }
          return library
        } catch CocoaError.fileReadNoSuchFile {
          return AppLibrary()
        }
      },
      save: { library in
        try FileManager.default.createDirectory(
          at: url.deletingLastPathComponent(),
          withIntermediateDirectories: true
        )
        try JSONEncoder().encode(library).write(to: url, options: .atomic)
      },
      reveal: { NSWorkspace.shared.activateFileViewerSelecting([$0]) }
    )
  }
}
