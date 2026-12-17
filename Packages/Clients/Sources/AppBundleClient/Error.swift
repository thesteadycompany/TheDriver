import Foundation

public enum AppBundleError: LocalizedError {
  case notSupportedFormat
  case missingFile
  case invalidAPK
  case changedIdentity

  public var errorDescription: String? {
    switch self {
    case .notSupportedFormat:
      "지원하는 앱 파일을 선택해 주세요. (.app, .apk)"
    case .missingFile:
      "원본 파일을 찾을 수 없습니다. 파일을 다시 선택해 주세요."
    case .invalidAPK:
      "APK와 Android SDK의 aapt 또는 apkanalyzer를 확인해 주세요."
    case .changedIdentity:
      "앱 식별자가 다릅니다. 기존 항목과 별도로 새 앱을 등록해 주세요."
    }
  }
}
