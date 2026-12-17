# TheDriver 작업 지침

TheDriver는 iOS 시뮬레이터와 Android 에뮬레이터를 제어하는 SwiftUI 기반 macOS 앱이다. 이 지침은 저장소 전체에 적용한다.

## 작업별 지침

변경 전에 해당 작업의 문서를 읽고 그 안의 규칙을 따른다. 여러 영역을 수정하면 관련 문서를 함께 확인한다.

| 작업 | 읽을 문서 |
| --- | --- |
| Swift 코드 작성 및 서식 변경 | [Swift 코드 스타일](CONTRIBUTING.md#swift-코드-스타일), [SwiftFormat 설정](.swiftformat) |
| 타깃 추가, 패키지 의존성 변경 | [패키지 구조](docs/architecture.md#패키지-구조) |
| 리듀서, 탭, 시트, 공유 상태 변경 | [TCA와 화면 흐름](docs/architecture.md#tca와-화면-흐름) |
| 기기 제어, 파일 분석, 프로세스 실행 | [Client 구현](docs/architecture.md#client-구현) |
| SwiftUI 화면, 공통 UI, 테마 변경 | [디자인 시스템](docs/design-system.md) |
| 테스트 추가 및 변경 | [테스트 작성 가이드](docs/testing.md) |
| 실행 환경, 설치 및 로그 사용법 변경 | [README](README.md), [기기 설정과 문제 해결](docs/device-setup.md) |

## 공통 규칙

- 사용자에게 보이는 문구는 한국어로 작성한다.
- Swift 파일을 변경하면 저장소 루트에서 `./Scripts/format.sh --lint`로 검사한다. 서식을 일괄 적용할 때는 `./Scripts/format.sh`를 사용한다.
- 식별자는 `baseURL`, `deviceID`처럼 표기한다. SwiftUI 뷰 빌더에서는 명시적 `return`을 생략하고, 합성 가능한 `Equatable`은 직접 구현하지 않는다.
- 각 `Package.swift`에서 일반 타깃을 먼저, 테스트 타깃을 그다음에 배치하고 각 그룹을 이름순으로 정렬한다.
- 새 Feature에는 대응하는 테스트 타깃을 함께 추가한다. 새 Client에도 가능한 한 테스트를 추가한다. 공개 API나 액션 계약이 바뀌면 영향을 받는 테스트를 같은 변경에서 갱신한다.
- 사용법이나 개발 규칙이 바뀌면 해당 문서를 함께 갱신한다. 새 화면 흐름은 [유지할 동작](docs/architecture.md#유지할-동작)에 기록한다.
- 변경 범위에 맞춰 [테스트와 빌드](CONTRIBUTING.md#테스트와-빌드)를 실행한다. 커밋 시 [기여 가이드](CONTRIBUTING.md#커밋-메시지)를 따른다.
- 앱 빌드의 기준은 [Xcode 워크스페이스의 Package.resolved](TheDriver.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved)다. 패키지별 잠금 파일로 덮어쓰지 않는다.
- `Packages/**/.build/`, `Packages/**/.swiftpm/`, `xcuserdata/`, `*.xcuserstate`는 직접 수정하거나 커밋하지 않는다.
