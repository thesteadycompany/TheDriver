# 테스트 작성 가이드

TheDriver의 단위 테스트는 Swift Testing으로 작성한다. 테스트 하나에 하나의 행동 시나리오를 담고, 그 행동을 보장하는 데 필요한 결과는 함께 검증한다. 테스트 실행 명령은 [기여 가이드](../CONTRIBUTING.md#테스트와-빌드)를 따른다.

## 이름과 설명

- 파일과 타입 이름은 대상 이름에 `Tests`를 붙인다. 테스트 모음은 `struct`로 선언하고 `@Suite("앱 센터")`처럼 대상의 한글 이름을 지정한다.
- 함수 이름은 `test` 접두사 없이 영어 `lowerCamelCase`로 작성한다. 행동과 기대 결과가 드러나도록 `importingMultipleBuildsPreservesOtherEntries()`처럼 짓는다.
- 모든 `@Test`의 첫 번째 인자에 한글 설명을 적는다. 테스트 목록만 읽어도 동작을 알 수 있도록 “여러 빌드를 등록하면 기존 항목을 유지한다”처럼 조건과 결과를 함께 쓴다.
- 테스트가 많아져 동작별 구분이 필요하면 관련 테스트를 중첩 `@Suite`로 묶는다.

## Given / When / Then

BDD 방식으로 초기 조건, 실행, 기대 결과를 구분한다. 각 단계는 빈 줄과 주석으로 표시한다.

```swift
import Testing

@testable import AppBundleClient

@Suite("앱 번들 분석")
struct AppBundleClientTests {
  @Test("aapt 출력에서 버전 정보를 제외하고 패키지 이름을 추출한다")
  func parsingAAPTOutputExtractsPackageName() {
    // Given
    let output = "package: name='com.example.app' versionCode='1' versionName='1.0'"

    // When
    let packageName = parseAAPTPackageName(output)

    // Then
    #expect(packageName == "com.example.app")
  }
}
```

- **Given**에서 입력값, 초기 상태, 테스트용 의존성을 준비한다. 함수 인자만으로 준비가 끝나면 생략한다.
- **When**에서 검증할 동작을 실행한다.
- **Then**에서 반환값, 상태 변화, 전달된 이벤트나 외부 호출을 검증한다. 실행과 검증을 함께 하는 `TestStore.send`에서는 `// When & Then`으로 합쳐도 된다.

## 여러 입력값 검증

같은 동작을 다른 입력값이나 경계값으로 반복 검증할 때는 `@Test(arguments:)`를 사용한다. 입력마다 별도 케이스로 실행되어 실패한 값을 식별할 수 있다.

```swift
@Test(
  "실행 중인 기기 이름을 조회하면 줄바꿈 뒤의 OK 응답을 제외한다",
  arguments: [
    ("Medium_Phone_API_36.1\nOK", "Medium_Phone_API_36.1"),
    ("Pixel_4a\rOK\r\n", "Pixel_4a"),
  ]
)
func parsingRunningAVDNameIgnoresOKResponse(output: String, expected: String) {
  // When
  let name = parseRunningAVDName(output)

  // Then
  #expect(name == expected)
}
```

- 기대값이 같으면 입력값 배열을 전달한다. 입력값마다 기대값이 정해져 있으면 위 예시처럼 튜플 배열로 짝을 유지한다.
- 값의 역할을 구분하기 어려우면 [에뮬레이터 명령 테스트](../Packages/Clients/Tests/EmulatorClientTests/EmulatorClientTests.swift)의 `CommandCase`처럼 필드에 이름을 붙인 구조체를 사용한다.
- 성공과 실패, iOS와 Android처럼 의존성이나 검증 흐름이 달라 본문에 분기가 필요하면 테스트를 분리한다.

## 검증 방법

| 상황 | 작성 예시 |
| --- | --- |
| 값이나 조건을 확인하고 나머지 검증도 실행할 때 | `#expect(status.isReady)` |
| 다음 검증에 값이 반드시 필요할 때 | `let device = try #require(devices.first)` |
| 인덱스로 두 항목을 확인하기 전 | `try #require(devices.count == 2)` |
| 특정 오류를 기대할 때 | `#expect(throws: SomeError.self) { try operation() }` |
| 호출되면 안 되는 테스트용 클로저가 실행될 때 | `Issue.record("기기를 선택하지 않았는데 설치를 요청했습니다.")` |

`try #require`를 사용하는 테스트는 `throws`로 선언한다. 복잡한 상태나 컬렉션의 차이를 확인할 때는 `FeatureCore`에서 제공하는 `expectNoDifference`를 활용한다.

## TCA 테스트

리듀서 테스트에 `@MainActor`를 적용하고 각 테스트에서 새 `TestStore`를 만든다. 사용자 입력은 `send`로 전달하고, Effect가 보낸 액션은 `receive`로 확인한다. 각 단계에서 변경될 상태만 명시한다.

```swift
@Test("온보딩이 나타나면 개발 환경을 검사하고 준비 완료를 알린다")
func appearingChecksEnvironmentAndReportsReadiness() async {
  // Given
  let status = makeReadyStatus()
  let store = TestStore(initialState: .init()) {
    OnboardingFeature().body
  } withDependencies: {
    $0[DeveloperToolsClient.self].checkEnvironment = { status }
  }

  // When & Then
  await store.send(.view(.onAppear)) {
    $0.isChecking = true
  }
  await store.receive(\.local.environmentStatusLoaded, status) {
    $0.environmentStatus = status
    $0.isChecking = false
  }
  await store.receive(\.delegate.environmentReadinessChanged, true)
}
```

`TestStore`의 기본 검증 수준을 유지한다. 일부 액션이나 상태 변화를 검증에서 제외할 때는 범위를 좁히고 이유를 주석으로 남긴다. [온보딩 테스트](../Packages/Feature/Tests/OnboardingTests/OnboardingFeatureTests.swift)에서 설치 진행과 실패를 검증하는 흐름도 확인할 수 있다.

## 테스트 데이터와 격리

- 반복되는 데이터는 테스트 파일의 `private extension`에 `make`로 시작하는 생성 함수로 둔다. 기본값을 활용해 시나리오에 중요한 값만 호출부에 드러낸다. 여러 타깃에서 중복이 쌓이면 공통 모듈을 검토한다.
- Client 테스트에서는 기기나 설치 환경에 의존하지 않도록 명령 출력과 파일 경로를 직접 준비한다. [개발 환경 검사 테스트](../Packages/Clients/Tests/DeveloperToolsClientTests/ToolsEnvironmentCheckerTests.swift)처럼 파일 존재 여부를 주입할 수 있다.
- 병렬 실행을 기본으로 두고, 호출 기록과 변경 가능한 상태는 케이스마다 새로 만든다. [앱 센터 테스트](../Packages/Feature/Tests/AppCenterTests/AppCenterFeatureTests.swift)처럼 `@Shared` 값은 `Shared(value:)`로 격리한다. 격리가 어려운 자원이 있을 때만 이유를 남기고 해당 범위에 `.serialized`를 적용한다.
- 시간, 날짜, UUID는 테스트에서 제어한다. 지연 동작은 [로그 검색 테스트](../Packages/Feature/Tests/DeviceLoggingTests/DeviceLoggingFeatureTests.swift)처럼 `TestClock`을 주입하고 `advance`로 진행한다.
- 동시에 시작한 작업의 완료 순서가 중요하면 [기기 목록 테스트](../Packages/Feature/Tests/DeviceListTests/DeviceListFeatureTests.swift)처럼 응답 시점을 직접 제어한다. 스트림은 종료하거나 취소하고, Effect가 끝난 뒤에만 확인할 수 있는 결과는 `await store.finish()` 후에 검증한다.
