import Foundation
import Testing

@testable import AppBundleClient

@Suite("앱 번들 분석")
struct AppBundleClientTests {
  @Test(
    "apkanalyzer 출력에서 앞뒤 공백과 줄바꿈을 제거하고 패키지 이름을 반환한다",
    arguments: ["com.example.app\n", "  com.example.app\r\n", "com.example.app"]
  )
  func parsingAPKAnalyzerOutputTrimsPackageName(output: String) {
    // When
    let packageName = parseAPKAnalyzerPackageName(output)

    // Then
    #expect(packageName == "com.example.app")
  }

  @Test("apkanalyzer 출력이 비어 있거나 공백만 있으면 nil을 반환한다", arguments: ["", "\n\n", " \t "])
  func parsingBlankAPKAnalyzerOutputReturnsNil(output: String) {
    // When
    let packageName = parseAPKAnalyzerPackageName(output)

    // Then
    #expect(packageName == nil)
  }

  @Test("aapt 출력에서 버전 정보를 제외하고 패키지 이름을 추출한다")
  func parsingAAPTOutputExtractsPackageName() {
    // Given
    let output = "package: name='com.example.app' versionCode='1' versionName='1.0'"

    // When
    let packageName = parseAAPTPackageName(output)

    // Then
    #expect(packageName == "com.example.app")
  }

  @Test(
    "aapt 출력에 패키지 이름이 없거나 따옴표가 닫히지 않으면 nil을 반환한다",
    arguments: ["application-label:'Demo'", "package: name='com.example.app", ""]
  )
  func parsingMalformedAAPTOutputReturnsNil(output: String) {
    // When
    let packageName = parseAAPTPackageName(output)

    // Then
    #expect(packageName == nil)
  }
}

extension AppBundleClientTests {
  @Test("aapt 출력에서 앱 이름, 버전, 빌드 번호와 이미지 아이콘을 읽는다")
  func readingAPKMetadataSelectsRasterIcon() {
    // Given
    let output = """
    package: name='com.example' versionCode='23' versionName='1.2'
    application-label:'테스트'
    application-icon-160:'res/icon.png'
    application-icon-320:'res/icon.xml'
    """

    // When
    let metadata = APKMetadata(output)

    // Then
    #expect(metadata.name == "테스트")
    #expect(metadata.version == "1.2")
    #expect(metadata.buildNumber == "23")
    #expect(metadata.icon == "res/icon.png")
  }

  @Test("부가 정보가 없는 APK는 표시할 이름과 버전을 비워 둔다")
  func missingAPKMetadataAllowsFallback() {
    // When
    let metadata = APKMetadata("package: name='com.example' versionCode='2' versionName=''")

    // Then
    #expect(metadata.version == nil)
    #expect(metadata.icon == nil)
    #expect(metadata.name == nil)
  }

  @Test("같은 경로의 Info.plist가 변경되면 새 버전과 빌드 번호를 읽는다")
  func refreshingIOSBundleReadsNewMetadata() async throws {
    // Given
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).app")
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: url) }
    try Data().write(to: url.appendingPathComponent("Demo"))
    func writeInfo(_ number: String) throws {
      let info = [
        "CFBundleIdentifier": "test",
        "CFBundleExecutable": "Demo",
        "CFBundleShortVersionString": "1.\(number)",
        "CFBundleVersion": number,
      ]
      try PropertyListEncoder().encode(info).write(to: url.appendingPathComponent("Info.plist"))
    }
    try writeInfo("1")
    let original = try await AppBundleClient.liveValue.appBundle(url: url)

    // When
    try writeInfo("2")
    let updated = try await AppBundleClient.liveValue.refresh(original)

    // Then
    #expect(original.name == url.deletingPathExtension().lastPathComponent)
    #expect(original.buildNumber == "1")
    #expect(updated.buildNumber == "2")
    #expect(updated.version == "1.2")
  }
}
