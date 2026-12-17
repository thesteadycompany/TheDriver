import ClientCore
import Foundation
import Testing

@testable import AppLibraryClient

@Suite("앱 보관함 저장")
struct AppLibraryClientTests {
  @Test("저장한 빌드와 즐겨찾기, 기기, 실행 이력을 새 클라이언트에서 복원한다")
  func reopeningLibraryRestoresEntries() throws {
    // Given
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: url) }
    let client = AppLibraryClient.file(at: url)
    var library = try client.load()
    #expect(library.entries.isEmpty)
    let bundle = AppBundle(
      id: "demo",
      platform: .ios,
      name: "앱",
      executableName: "Demo",
      url: URL(fileURLWithPath: "/tmp/demo.app"),
      version: "1.0",
      buildNumber: "3"
    )
    let device = AppLibrary.Device(id: "test", name: "테스트")
    var entry = AppLibrary.Entry(id: UUID(), bundle: bundle)
    entry.isFavorite = true
    entry.recordLaunch(at: .distantPast, on: device)
    library.entries = [entry]
    library.devices[bundle.deviceKey] = device

    // When
    try client.save(library)

    // Then
    #expect(try AppLibraryClient.file(at: url).load() == library)
  }

  @Test("손상된 저장 파일은 빈 보관함으로 덮어쓰지 않는다")
  func invalidJSONThrows() throws {
    // Given
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: url) }
    try Data("bad".utf8).write(to: url)

    // When & Then
    #expect(throws: DecodingError.self) { try AppLibraryClient.file(at: url).load() }
    #expect(try String(contentsOf: url, encoding: .utf8) == "bad")
  }
}
