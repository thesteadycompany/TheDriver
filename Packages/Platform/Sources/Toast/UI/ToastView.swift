import DesignSystem
import SwiftUI

struct ToastView: View {
  @Environment(\.theme) private var theme
  let toast: Toast
  @Binding var isPresented: Bool
  
  var body: some View {
    VStack {
      ToastContentView(toast: toast)
        .shadow(theme.shadow.floating)
        .padding(.horizontal, theme.spacing.large)
        .padding(.top, theme.spacing.xxLarge)
      
      Spacer()
    }
    .offset(y: isPresented ? 0 : -200)
    .opacity(isPresented ? 1 : 0)
    .animation(.spring(duration: 0.4), value: isPresented)
  }
}
