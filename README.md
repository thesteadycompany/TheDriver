# TheDriver

TheDriver는 iOS 시뮬레이터와 Android 에뮬레이터를 한곳에서 관리하는 macOS 앱입니다.
기기를 켜고, 빌드한 앱을 설치해 실행한 뒤, 해당 앱의 로그를 실시간으로 검색할 수 있습니다.

## 빌드 및 실행

1. **macOS 26.2 이상**에서 Swift 6.4 이상을 지원하는 Xcode를 준비합니다. 개별 Swift 패키지는 macOS 15부터 지원합니다.
2. [TheDriver.xcodeproj](TheDriver.xcodeproj)를 Xcode에서 열고 패키지 의존성 해석이 끝날 때까지 기다립니다.
3. **TheDriver** 스킴과 **My Mac**을 선택하고 `⌘R`로 실행합니다.

터미널에서는 저장소 루트에서 다음 명령으로 Debug 빌드를 확인할 수 있습니다.

```sh
xcodebuild -project TheDriver.xcodeproj -scheme TheDriver -configuration Debug build
```

### 처음 실행할 때

**Android만 사용해도 Xcode 환경 검사를 통과해야 합니다.** 시작 화면은 `/Applications/Xcode.app`, 그 안의 Simulator 앱, `xcrun simctl help` 실행 여부를 확인합니다. 설정을 마친 뒤 **다시 확인**을 누르세요.

| 대상 | 준비할 환경 | 설치할 파일 |
| --- | --- | --- |
| iOS | Xcode에서 iOS 시뮬레이터 런타임을 설치하고 가상 기기를 준비합니다. | iOS Simulator용으로 빌드한 `.app` |
| Android | Android SDK에 Platform-Tools와 Emulator를 설치하고 가상 기기(AVD)를 만듭니다. APK의 패키지 이름을 읽으려면 `apkanalyzer` 또는 `aapt`도 필요합니다. | 에뮬레이터에 설치할 수 있는 `.apk` |

Android 도구는 앱 실행 환경의 `ANDROID_SDK_ROOT`, `ANDROID_HOME`, `~/Library/Android/sdk`, `PATH` 순으로 찾습니다. SDK가 다른 경로에 있다면 Xcode 스킴의 **Run → Arguments → Environment Variables**에서 `ANDROID_HOME`에 SDK의 절대 경로를 지정하세요.

## 앱 설치부터 로그 확인까지

1. **목록**에서 플랫폼을 고르고 기기를 켭니다. Android는 부팅이 끝난 기기만 앱 센터에서 선택할 수 있습니다.
2. **앱 센터**에 파일을 드래그하거나 **+** 버튼으로 엽니다. 새 파일을 열면 이전 파일이 교체됩니다.
3. **기기를 선택해 주세요**를 눌러 대상 기기를 선택하고 **저장하기 → 설치 및 실행**을 누릅니다.
4. **로그**에서 실행한 앱 이름과 기기 ID를 확인합니다. 최근 500줄에서 검색하고 이전·다음 결과로 이동할 수 있습니다. **지우기**는 화면의 로그를 비우고 **취소**는 수집을 멈춥니다.

### 기기나 로그가 보이지 않을 때

| 증상 | 확인할 사항 |
| --- | --- |
| iOS 기기가 목록에 없음 | `xcrun simctl list devices available`에 대상 기기가 있는지 확인합니다. |
| Android 기기가 목록에 없음 | SDK의 `emulator/emulator -list-avds`로 생성된 기기를, `platform-tools/adb devices`로 연결 상태를 확인합니다. |
| APK를 열 수 없음 | `apkanalyzer`(Command-line Tools) 또는 `aapt`(Build-Tools)가 앱 실행 환경에서 동작하는지 확인합니다. |
| iOS 로그가 비어 있음 | OSLog의 `subsystem`이 앱의 번들 ID와 일치해야 합니다. 로그 화면을 연 상태에서 해당 동작을 다시 실행합니다. |
| Android 로그가 비어 있음 | 실행한 패키지의 프로세스 ID로 logcat을 필터링합니다. 대상 앱이 여전히 실행 중인지 확인합니다. |

## 코드 구조

SwiftUI와 The Composable Architecture(TCA)를 사용합니다. [앱 진입점](Application/Sources/App.swift)에서 루트 Store를 만들고 각 Swift 패키지가 다음 역할을 맡습니다.

| 패키지 | 역할 | 직접 의존하는 로컬 패키지 |
| --- | --- | --- |
| [App](Packages/App/Package.swift) | 루트 화면, 탭 구성, 온보딩 표시 | Feature, Platform |
| [Feature](Packages/Feature/Package.swift) | 기기 목록과 선택, 앱 센터, 로그, 온보딩 | Clients, Platform |
| [Clients](Packages/Clients/Package.swift) | 개발 환경 검사, 앱 파일 분석, 기기 제어와 로그 수집 | Platform |
| [Platform](Packages/Platform/Package.swift) | 공통 모델, 디자인 시스템, 토스트, 공통 모듈 내보내기 | 없음 |

디자인 시스템은 [BrianUI 0.3.2](https://github.com/thebriancompany/swift-brian-ui/tree/0.3.2)를 사용합니다. Platform의 `DesignSystem`이 BrianUI를 다시 내보내므로 화면에서는 `FeatureCore`를 통해 컴포넌트와 `@Environment(\.theme)`의 기본 테마를 사용할 수 있습니다.

## 테스트

저장소 루트에서 변경한 패키지에 해당하는 명령을 실행합니다.

```sh
swift test --package-path Packages/Clients
swift test --package-path Packages/Feature
swift test --package-path Packages/App
```

Platform의 공통 모델이나 의존성을 변경했다면 이를 사용하는 패키지의 테스트도 실행합니다.
작업 및 커밋 규칙은 [기여 가이드](CONTRIBUTING.md), 코드 변경 지침은 [AGENTS.md](AGENTS.md)에 정리되어 있습니다.
