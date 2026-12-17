# 아키텍처

TheDriver는 SwiftUI와 The Composable Architecture(TCA)를 사용한다.

## 패키지 구조

[앱 진입점](../Application/Sources/App.swift)에는 `@main`과 루트 Store 초기화를 둔다. 새 기능은 역할에 맞는 Swift 패키지에 타깃으로 추가한다.

| 패키지 | 역할 | 직접 의존하는 로컬 패키지 |
| --- | --- | --- |
| [App](../Packages/App/Package.swift) | 루트 화면, 탭 구성, 온보딩 표시 | Feature, Platform |
| [Feature](../Packages/Feature/Package.swift) | 기기 목록과 선택, 앱 센터, 로그, 온보딩 | Clients, Platform |
| [Clients](../Packages/Clients/Package.swift) | 개발 환경 검사, 앱 파일 분석, 기기 제어와 로그 수집 | Platform |
| [Platform](../Packages/Platform/Package.swift) | 공통 모델, 디자인 시스템, 토스트, 공통 모듈 내보내기 | 없음 |

- [App](../Packages/App/Sources)은 루트와 탭을 조합한다. 화면별 리듀서와 뷰는 [Feature](../Packages/Feature/Sources)에 둔다.
- Feature에서는 TCA, Entities, DesignSystem을 [FeatureCore](../Packages/Platform/Sources/FeatureCore/FeatureCore.swift)를 통해 가져온다.
- [Platform](../Packages/Platform/Sources)은 상위 패키지에 의존하지 않는다. 공유 모델은 `Entities`에, 앱 공통 UI는 [DesignSystem](design-system.md)에 둔다.

## TCA와 화면 흐름

- `XFeature.swift`에 `@Reducer`를 적용한 리듀서를 정의한다. 내부에 `@ObservableState`를 적용한 `State: Equatable`과 `@CasePathable`을 적용한 `Action`을 둔다. 뷰는 `XView.swift`로 분리한다.
- 사용자 입력은 `ViewAction`의 `Action.View`로 전달한다. 바인딩이 필요한 화면에서만 `BindableAction`과 `BindingReducer()`를 사용한다.
- `Reduce`는 액션을 분기하고 처리는 `view`, `child`, `onboarding`처럼 역할이 드러나는 함수에 맡긴다. 알려진 케이스는 가능한 한 명시적으로 처리한다.
- 상시 표시되는 자식은 [MainTabFeature](../Packages/App/Sources/MainTab/MainTabFeature.swift)처럼 `Scope`로 연결한다. 선택적으로 표시하는 화면에는 `@Presents`와 `.ifLet`을 사용한다.
- 부모는 자식의 `Action.Delegate`로 전달된 이벤트를 처리한다. 자식의 `Local`이나 `View` 내부 케이스에 의존하지 않는다.

### 유지할 동작

- [AppFeature](../Packages/App/Sources/App/AppFeature.swift)는 온보딩의 `environmentReadinessChanged`를 받아 시트 표시 여부를 결정한다. [AppView](../Packages/App/Sources/App/AppView.swift)는 설정 중에도 메인 탭을 유지한다.
- iOS와 Android 기기 선택 화면은 `delegate(.saveTapped(appBundle:device:))`로 선택 결과를 보낸다. 앱 센터는 플랫폼과 앱 식별자별로 마지막 기기(iOS UDID 또는 Android AVD 이름)를 저장하고 선택 화면을 닫는다. 같은 앱의 여러 빌드는 선택을 공유한다.
- 앱 센터는 처음 열릴 때 `AppLibraryClient`로 Application Support의 JSON을 복원한다. 파일 경로별 항목은 고유 UUID를 가지며 즐겨찾기와 최근 10회 성공 이력을 보존한다. 앱 센터 진입과 앱 활성화, 설치 직전에 원본을 확인한다. 기기 준비부터 실행까지 한 번에 한 항목만 처리한다.
- 앱 센터는 실행 성공 후 [`@Shared(.runningApp)`](../Packages/Platform/Sources/FeatureCore/RunningApp+Shared.swift)을 갱신한다. `MainTabFeature`는 `delegate(.appLaunched)`를 받아 로그 화면의 이전 수집 상태를 초기화한다. 같은 앱을 다시 실행한 경우도 새 수집으로 구분한다. 현재 탭은 유지하고 `delegate(.showLogs)`를 받으면 로그 탭으로 이동한다. 로그 화면에서 수집을 취소해도 실행 대상은 유지한다.

새 화면 흐름을 추가할 때는 부모가 받는 이벤트와 루트 화면을 어떻게 유지하는지 이 절에 기록한다.

## Client 구현

- 파일 분석, 프로세스 실행, 기기 제어는 [Clients](../Packages/Clients/Sources)에 둔다. Client 타깃은 Platform의 [ClientCore](../Packages/Platform/Sources/ClientCore/ClientCore.swift)에 의존하며, 이 모듈은 `Entities`를 다시 내보낸다.
- Client API는 `Client.swift`에 `@DependencyClient`로 선언하고 실제 구현은 `Live.swift`의 `DependencyKey`로 연결한다. 리듀서에서는 `@Dependency`로 주입한다. [SimulatorClient](../Packages/Clients/Sources/SimulatorClient)를 참고한다.
- 비동기 작업에는 `async`와 `throws`를 우선 사용하고 동시성 경계를 넘는 값은 `Sendable`을 고려한다.
