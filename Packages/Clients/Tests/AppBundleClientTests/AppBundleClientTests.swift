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
