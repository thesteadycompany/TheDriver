# 디자인 시스템

TheDriver는 [BrianUI 0.3.2](https://github.com/thebriancompany/swift-brian-ui/tree/0.3.2)의 기본 테마를 사용한다. 버전은 [Platform의 Package.swift](../Packages/Platform/Package.swift)에서 고정한다.

## 화면에서 사용하기

[DesignSystem](../Packages/Platform/Sources/DesignSystem/DesignSystem.swift)이 BrianUI를 다시 내보낸다. Feature의 뷰에서는 [FeatureCore](../Packages/Platform/Sources/FeatureCore/FeatureCore.swift)를 통해 테마와 컴포넌트를 가져온다.

```swift
import FeatureCore
import SwiftUI

struct DeviceSummary: View {
  @Environment(\.theme) private var theme
  let name: String

  var body: some View {
    HStack(spacing: theme.spacing.small) {
      Text(name)
        .typography(theme.typography.label.large)
        .foregroundStyle(theme.color.foreground.primary)

      BrianBadge(title: "실행 중")
        .badgeTone(.brand)
    }
    .cardContainer()
  }
}
```

색상, 글꼴, 간격, 모서리 반경은 각각 `theme.color`, `theme.typography`, `theme.spacing`, `theme.radius`에서 가져온다. 앱 공통 스타일은 [DesignSystem](../Packages/Platform/Sources/DesignSystem)에 두고 화면 전용 컴포넌트는 해당 Feature에 둔다.

## 컴포넌트 선택

| 용도 | 적용 방식 | 앱에서 쓰는 예 |
| --- | --- | --- |
| 주요 동작 | SwiftUI `Button`에 `.buttonStyle(.brian(.solid))`와 `.buttonTone(.brand)` 적용 | [설치 및 실행](../Packages/Feature/Sources/AppCenter/Components/AppBundleCell.swift) |
| 보조 동작 | `.buttonStyle(.brian(.weak))` 적용 | [다시 확인](../Packages/Feature/Sources/Onboarding/OnboardingView.swift) |
| 필터 선택 | `BrianChip`에 현재 선택 여부를 전달하고 탭하면 뷰 액션 전송 | [플랫폼 필터](../Packages/Feature/Sources/DeviceList/DeviceListView.swift) |
| 상태 표시 | `BrianBadge`에 상태 문구와 `.badgeTone` 적용 | [기기 상태](../Packages/Feature/Sources/DeviceList/Components/DeviceStateBadge.swift) |
| 검색 입력 | `BrianTextField`에 Store의 입력값과 변경 액션을 바인딩 | [로그 검색](../Packages/Feature/Sources/DeviceLogging/DeviceLoggingView.swift) |
| 선택 가능한 카드 | `.cardContainer(isSelected:)`로 선택을 표시하고 버튼에 `.press` 적용 | [기기 선택](../Packages/Feature/Sources/DevicePicker/Components/DevicePickerCell.swift) |

[카드 스타일](../Packages/Platform/Sources/DesignSystem/Views/CardContainer.swift)은 안쪽 여백, 배경, 테두리를 함께 적용한다. 일반 카드는 `.cardContainer()`를 사용한다.
