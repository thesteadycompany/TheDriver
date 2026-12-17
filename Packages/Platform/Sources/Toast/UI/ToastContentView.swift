import DesignSystem
import SwiftUI

struct ToastContentView: View {
  @Environment(\.theme) private var theme
  let toast: Toast
  
  var body: some View {
    HStack(spacing: .zero) {
      icon
      message
    }
    .padding(.vertical, theme.spacing.large)
    .padding(.horizontal, theme.spacing.xLarge)
    .background {
      Capsule()
        .foregroundStyle(theme.color.background.elevated)
    }
  }
  
  private var message: some View {
    Text(toast.message)
      .typography(theme.typography.title.medium)
      .foregroundStyle(theme.color.foreground.primary)
  }
  
  @ViewBuilder
  private var icon: some View {
    switch toast.style {
    case .plain:
      EmptyView()
      
    case .success:
      Image(systemName: "checkmark.circle.fill")
        .renderingMode(.template)
        .resizable()
        .frame(width: theme.spacing.xLarge, height: theme.spacing.xLarge)
        .foregroundStyle(theme.color.foreground.positive.normal)
        .padding(.trailing, theme.spacing.large)
      
    case .failure:
      Image(systemName: "x.circle.fill")
        .renderingMode(.template)
        .resizable()
        .frame(width: theme.spacing.xLarge, height: theme.spacing.xLarge)
        .foregroundStyle(theme.color.foreground.critical.normal)
        .padding(.trailing, theme.spacing.large)
      
    case .warning:
      Image(systemName: "exclamationmark.triangle.fill")
        .renderingMode(.template)
        .resizable()
        .frame(width: theme.spacing.xLarge, height: theme.spacing.xLarge)
        .foregroundStyle(theme.color.foreground.warning.strong)
        .padding(.trailing, theme.spacing.large)
    }
  }
}
