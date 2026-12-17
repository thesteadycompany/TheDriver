# 기기 설정과 문제 해결

## 처음 실행할 때

**Android만 사용해도 Xcode 환경 검사를 통과해야 합니다.** 시작 화면은 `xcode-select -p`로 선택된 Xcode에서 Device Hub 또는 Simulator 앱을 찾고, `xcrun simctl help`가 실행되는지 확인합니다. 선택된 경로가 Xcode의 개발자 디렉터리가 아니면 `/Applications/Xcode.app`에서 앱을 찾습니다.

Xcode 27에서는 Device Hub가 있으면 별도로 Simulator 앱을 설치할 필요가 없습니다. 검사가 실패하면 Xcode의 **Settings → Locations → Command Line Tools**에서 사용할 Xcode를 선택한 뒤 TheDriver에서 **다시 확인**을 누르세요.

| 대상 | 준비할 환경 | 설치할 파일 |
| --- | --- | --- |
| iOS | Xcode에서 iOS 시뮬레이터 런타임을 설치하고 가상 기기를 준비합니다. | iOS Simulator용으로 빌드한 `.app` |
| Android | Android SDK에 Platform-Tools와 Emulator를 설치하고 가상 기기(AVD)를 만듭니다. APK의 패키지 이름을 읽으려면 `apkanalyzer` 또는 `aapt`도 필요합니다. | 에뮬레이터에 설치할 수 있는 `.apk` |

Android 도구는 앱 실행 환경의 `ANDROID_SDK_ROOT`, `ANDROID_HOME`, `~/Library/Android/sdk`, `PATH` 순으로 찾습니다. SDK가 다른 경로에 있다면 Xcode 스킴의 **Run → Arguments → Environment Variables**에서 `ANDROID_HOME`에 SDK의 절대 경로를 지정하세요.

앱 센터에서 종료된 기기를 선택하면 설치할 때 자동으로 부팅합니다. iOS는 UDID로, Android는 AVD 이름으로 기기를 찾습니다. Android는 2초마다 부팅 상태를 확인하며 최대 180초 동안 기다립니다.

준비가 끝나면 [앱 설치부터 로그 확인까지](../README.md#앱-설치부터-로그-확인까지)를 따라 하세요.

## 기기나 로그가 보이지 않을 때

| 증상 | 확인할 사항 |
| --- | --- |
| iOS 기기가 목록에 없음 | `xcrun simctl list devices available`에 대상 기기가 있는지 확인합니다. |
| Android 기기가 목록에 없음 | SDK의 `emulator/emulator -list-avds`로 생성된 기기를, `platform-tools/adb devices`로 연결 상태를 확인합니다. |
| 저장한 기기가 없음 | 시뮬레이터를 삭제했거나 AVD 이름이 바뀌면 카드에서 기기를 다시 선택합니다. |
| 기기 준비 시간 초과 | Android 부팅이 끝났는지 확인하고 **설치 및 실행**을 다시 누릅니다. |
| 원본 파일을 찾을 수 없음 | 카드에서 **파일 다시 선택**을 누르고 같은 앱 식별자의 파일을 연결합니다. |
| APK를 열 수 없음 | `apkanalyzer`(Command-line Tools) 또는 `aapt`(Build-Tools)가 앱 실행 환경에서 동작하는지 확인합니다. |
| iOS 로그가 비어 있음 | OSLog의 `subsystem`이 앱의 번들 ID와 일치해야 합니다. 로그 화면을 연 상태에서 해당 동작을 다시 실행합니다. |
| Android 로그가 비어 있음 | 실행한 패키지의 프로세스 ID로 logcat을 필터링합니다. 대상 앱이 여전히 실행 중인지 확인합니다. |
