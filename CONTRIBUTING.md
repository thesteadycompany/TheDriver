# 기여 가이드

## 변경 준비

- [실행 환경](README.md#빌드-및-실행)과 [패키지 구조](docs/architecture.md)를 확인하세요. UI를 변경할 때는 [디자인 시스템](docs/design-system.md)을 참고하세요.
- 작업 계획과 진행 상황은 이슈에서 관리하세요. 사용법이나 개발 규칙이 달라지면 해당 문서를 같은 변경에서 갱신하세요.

## Swift 코드 스타일

저장소 루트에서 다음 명령으로 앱, 패키지, 테스트의 Swift 파일을 정리하고 검사합니다.

```sh
./Scripts/format.sh
./Scripts/format.sh --lint
```

`--lint`는 파일을 수정하지 않고 서식이 맞지 않으면 실패합니다. [GitHub Actions](.github/workflows/swiftformat.yml)에서도 PR과 `main` 브랜치 푸시마다 같은 검사를 실행합니다.

[실행 스크립트](Scripts/format.sh)는 로컬에 설치된 SwiftFormat 0.64.7을 사용합니다. 해당 버전이 없으면 공식 배포본을 임시 폴더에 내려받아 SHA-256을 검증한 뒤 실행합니다. 앱 빌드에는 SwiftFormat 설치가 필요하지 않습니다.

[서식 설정](.swiftformat)의 주요 규칙은 다음과 같습니다.

- 공백 2칸으로 들여쓰고 120자를 기준으로 줄을 나눕니다. 여러 줄에 걸친 인자와 매개변수는 여는 괄호 다음 줄부터 하나씩 적습니다.
- `@Reducer`, `@ObservableState`, `@Test` 등은 선언 위에, `@Dependency`, `@Shared` 같은 프로퍼티 래퍼는 선언과 같은 줄에 둡니다.
- `switch`의 `case` 본문과 `guard`의 `else` 본문은 다음 줄에 적습니다. 여러 줄로 된 `case` 본문 뒤에는 빈 줄을 둡니다.

버전을 올릴 때는 스크립트의 버전과 공식 배포본 체크섬, 설정의 `--min-version`을 함께 갱신하세요.

## 문서 갱신

세부 설명과 예시는 `docs/`의 해당 주제 문서에 모으세요. 새 주제가 생기면 문서를 추가하고, 독자가 찾을 수 있도록 [README](README.md)의 관련 항목에서 연결하세요. 작업 지침이 포함된 문서는 [AGENTS.md](AGENTS.md#작업별-지침)에도 연결하세요.

## 테스트와 빌드

테스트는 Swift Testing으로 작성합니다. 이름과 한글 설명, Given / When / Then 구성, 입력값별 검증 방법은 [테스트 작성 가이드](docs/testing.md)를 참고하세요.

저장소 루트에서 변경한 패키지에 해당하는 명령을 실행합니다.

```sh
swift test --package-path Packages/Clients
swift test --package-path Packages/Feature
swift test --package-path Packages/App
```

Platform의 공통 모델이나 의존성을 변경했다면 이를 사용하는 패키지의 테스트도 실행합니다.

앱의 Debug 빌드는 다음 명령으로 확인합니다.

```sh
xcodebuild -project TheDriver.xcodeproj -scheme TheDriver -configuration Debug build
```

앱 동작이 바뀌면 Debug 빌드 후 [해당 흐름](README.md#앱-설치부터-로그-확인까지)을 확인하세요.

## 커밋 메시지

한 커밋에 하나의 논리적 변경을 담고, 제목은 `<Verb> <Target>` 형식의 영어 명령문으로 작성하세요.

- 대문자로 시작하는 동사를 사용하고 제목을 72자 이내로 유지하세요.
- `feat:`, `fix:` 같은 접두사와 끝 마침표는 생략하세요.

```text
Add Android device picker tests
Fix AppCenter launch on a booted emulator
Update the macOS setup guide
```

## 리뷰 요청

변경한 동작과 이유, 실행한 검증과 결과를 적어 주세요. 기기 제어나 로그 수집을 수정했다면 확인한 플랫폼과 재현 절차를 함께 남겨 주세요.
