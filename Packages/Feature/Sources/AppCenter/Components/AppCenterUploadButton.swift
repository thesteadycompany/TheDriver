import FeatureCore
import Foundation
import SwiftUI

struct AppCenterUploadButton: View {
  @Environment(\.theme) private var theme
  let action: () -> Void
  let onDropAppURLs: ([URL]) -> Void
  
  @State private var isDropTargeted = false
  
  var body: some View {
    HStack {
      VStack(alignment: .leading, spacing: .zero) {
        Text("앱 보관함")
          .typography(theme.typography.label.large)
          .foregroundStyle(theme.color.foreground.primary)
        
        Text("파일을 드래그하거나 + 버튼으로 추가하세요.")
          .typography(theme.typography.body.large)
          .foregroundStyle(theme.color.foreground.secondary)
          .padding(.top, theme.spacing.small)
        
        Text("iOS .app · Android .apk")
          .typography(theme.typography.body.large)
          .foregroundStyle(theme.color.foreground.secondary)
          .padding(.top, theme.spacing.xSmall)
      }
      
      Spacer()
      
      Button(action: action) {
        Label("앱 파일 선택", systemImage: "plus")
          .labelStyle(.iconOnly)
      }
      .buttonStyle(.brian(.weak, shape: .circle))
      .buttonTone(.brand)
    }
    .multilineTextAlignment(.leading)
    .frame(maxWidth: .infinity)
    .padding(theme.spacing.xLarge)
    .background {
      RoundedRectangle(cornerRadius: theme.radius.medium)
        .fill(
          isDropTargeted
            ? theme.color.background.brand.weak.normal
            : theme.color.background.elevated
        )
    }
    .overlay {
      RoundedRectangle(cornerRadius: theme.radius.medium)
        .stroke(
          isDropTargeted ? theme.color.border.brand.solid : theme.color.border.subtle,
          lineWidth: isDropTargeted ? 2 : 1
        )
    }
    .accessibilityIdentifier("appcenter.upload.dropzone")
    .accessibilityValue(isDropTargeted ? "targeted" : "idle")
    .dropDestination(for: URL.self) { items, _ in
      guard !items.isEmpty else { return false }
      onDropAppURLs(items)
      return true
    } isTargeted: { isTargeted in
      isDropTargeted = isTargeted
    }
  }
}
