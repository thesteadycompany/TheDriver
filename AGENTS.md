# TheDriver 작업 지침

TheDriver는 iOS 시뮬레이터와 Android 에뮬레이터를 제어하는 SwiftUI 기반 macOS 앱이다.
이 지침은 저장소 전체에 적용한다. 개발 환경과 패키지 의존성은 [README](README.md)를 참고한다.

## 변경 위치와 모듈 경계

- [Application](Application/Sources/App.swift)에는 `@main`과 루트 Store 초기화를 둔다. 새 기능은 해당 Swift 패키지에 타깃으로 추가한다.
- [App](Packages/App/Sources)에서 루트와 탭을 조합한다. 화면별 리듀서와 뷰는 [Feature](Packages/Feature/Sources)에 둔다.
- Feature에서는 TCA, Entities, DesignSystem을 [FeatureCore](Packages/Platform/Sources/FeatureCore/FeatureCore.swift)를 통해 가져온다.
- 파일 분석, 프로세스 실행, 기기 제어는 [Clients](Packages/Clients/Sources)에 둔다. Client 타깃은 Platform의 [ClientCore](Packages/Platform/Sources/ClientCore/ClientCore.swift)에 의존하며, 이 모듈은 `Entities`를 다시 내보낸다.
- [Platform](Packages/Platform/Sources)의 `Entities`에 공유 모델을 둔다. `DesignSystem`은 BrianUI를 다시 내보내고 앱 공통 UI를 제공한다. 상위 패키지에 의존하지 않는다.

## TCA와 화면 흐름

- `XFeature.swift`에 `@Reducer`를 적용한 리듀서를 정의한다. 내부에 `@ObservableState`를 적용한 `State: Equatable`과 `@CasePathable`을 적용한 `Action`을 둔다. 뷰는 `XView.swift`로 분리한다.
- 사용자 입력은 `ViewAction`의 `Action.View`로 전달한다. 바인딩이 필요한 화면에서만 `BindableAction`과 `BindingReducer()`를 사용한다.
- `Reduce`는 액션을 분기하고 처리는 `view`, `child`, `onboarding`처럼 역할이 드러나는 함수에 맡긴다. 알려진 케이스는 가능한 한 명시적으로 처리한다.
- 상시 표시되는 자식은 [MainTabFeature](Packages/App/Sources/MainTab/MainTabFeature.swift)처럼 `Scope`로 연결한다. 선택적으로 표시하는 화면에는 `@Presents`와 `.ifLet`을 사용한다.
- 부모는 자식의 `Action.Delegate`로 전달된 이벤트를 처리한다. 자식의 `Local`이나 `View` 내부 케이스에 의존하지 않는다.

### 유지할 동작

- [AppFeature](Packages/App/Sources/App/AppFeature.swift)는 온보딩의 `environmentReadinessChanged`를 받아 시트 표시 여부를 결정한다. [AppView](Packages/App/Sources/App/AppView.swift)는 설정 중에도 메인 탭을 유지한다.
- iOS와 Android 기기 선택 화면은 `delegate(.saveTapped(appBundle:device:))`로 선택 결과를 보낸다. 앱 센터가 해당 항목을 갱신하고 선택 화면을 닫는다.
- 앱 센터는 실행 성공 후 [`@Shared(.runningApp)`](Packages/Platform/Sources/FeatureCore/RunningApp+Shared.swift)을 갱신한다. 로그 화면에서 수집을 취소해도 이 선택은 유지한다.

## Client와 UI

- Client API는 `Client.swift`에 `@DependencyClient`로 선언하고 실제 구현은 `Live.swift`의 `DependencyKey`로 연결한다. 리듀서에서는 `@Dependency`로 주입한다. [SimulatorClient](Packages/Clients/Sources/SimulatorClient)를 참고한다.
- 비동기 작업에는 `async`와 `throws`를 우선 사용하고 동시성 경계를 넘는 값은 `Sendable`을 고려한다.
- 사용자에게 보이는 문구는 한국어로 작성한다. 색상, 글꼴, 간격, 모서리 반경은 [BrianUI](https://github.com/thebriancompany/swift-brian-ui/tree/0.3.2)의 `@Environment(\.theme)`에서 가져온다.
- 식별자는 `baseURL`, `deviceID`처럼 표기한다. SwiftUI 뷰 빌더에서는 명시적 `return`을 생략하고, 합성 가능한 `Equatable`은 직접 구현하지 않는다.

## 변경 후 확인

- 각 `Package.swift`에서 일반 타깃을 먼저, 테스트 타깃을 그다음에 배치하고 각 그룹을 이름순으로 정렬한다.
- 새 Feature에는 대응하는 테스트 타깃을 함께 추가한다. 새 Client에도 가능한 한 테스트를 추가한다. 공개 API나 액션 계약이 바뀌면 영향을 받는 테스트를 같은 변경에서 갱신한다.
- 새 화면 흐름을 추가할 때 부모가 받는 이벤트와 루트 화면 유지 방식을 기록한다. 사용법이나 모듈 경계가 바뀌면 해당 문서를 함께 수정한다.
- [패키지 테스트](README.md#테스트)와 [앱 빌드](README.md#빌드-및-실행)는 변경 범위에 맞춰 실행한다. 커밋 시 [기여 가이드](CONTRIBUTING.md)를 따른다.
- 앱 빌드의 기준은 [Xcode 워크스페이스의 Package.resolved](TheDriver.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved)다. 패키지별 잠금 파일로 덮어쓰지 않는다.
- `Packages/**/.build/`, `Packages/**/.swiftpm/`, `xcuserdata/`, `*.xcuserstate`는 직접 수정하거나 커밋하지 않는다.
