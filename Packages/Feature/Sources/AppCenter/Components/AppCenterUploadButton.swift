import FeatureCore
import Foundation
import SwiftUI

struct AppCenterUploadButton: View {
  @Environment(\.theme) private var theme
  let action: () -> Void
  let onDropAppURL: (URL) -> Void
  
  @State private var isDropTargeted = false
  
  var body: some View {
    HStack {
      VStack(alignment: .leading, spacing: .zero) {
        Text("파일을 업로드해 주세요")
          .typography(theme.typography.label.large)
          .foregroundStyle(theme.color.foreground.primary)
        
        Text("드래그 또는 + 버튼을 통해 업로드 해주세요.")
          .typography(theme.typography.body.large)
          .foregroundStyle(theme.color.foreground.secondary)
          .padding(.top, theme.spacing.small)
        
        Text("지원하는 파일 (.app, .apk)")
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
    .multilineTextAlignment(.center)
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
      guard let appURL = items.first(where: { ["app", "apk"].contains($0.pathExtension.lowercased()) }) else {
        return false
      }
      onDropAppURL(appURL)
      return true
    } isTargeted: { isTargeted in
      isDropTargeted = isTargeted
    }
  }
}
