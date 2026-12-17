import Foundation

public enum SimulatorError: Error {
  case notFound(path: String)
  case nonZeroExit(code: Int32, description: String)
  case invalidArguments(description: String)
}

extension SimulatorError: LocalizedError {
  public var errorDescription: String? {
    switch self {
    case let .notFound(path):
      "시뮬레이터 도구를 찾을 수 없습니다. \(path)"
    case let .nonZeroExit(code, description):
      "시뮬레이터 명령 실패 (\(code)) \(description)"
    case let .invalidArguments(description):
      "시뮬레이터 옵션을 확인해 주세요. \(description)"
    }
  }
}
