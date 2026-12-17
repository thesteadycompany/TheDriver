import BrianUI
import SwiftUI

extension View {
  public func cardContainer(isSelected: Bool = false) -> some View {
    modifier(CardContainerModifier(isSelected: isSelected))
  }
}

struct CardContainerModifier: ViewModifier {
  @Environment(\.theme) private var theme
  let isSelected: Bool

  func body(content: Content) -> some View {
    let shape = RoundedRectangle(cornerRadius: theme.radius.medium)
    content
      .padding(theme.spacing.large)
      .background(
        isSelected ? theme.color.background.brand.weak.normal : theme.color.background.elevated,
        in: shape
      )
      .overlay {
        shape.strokeBorder(isSelected ? theme.color.border.brand.solid : theme.color.border.subtle)
      }
  }
}
