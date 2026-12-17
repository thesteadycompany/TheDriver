import FeatureCore
import Foundation
import SwiftUI

@ViewAction(for: OnboardingFeature.self)
public struct OnboardingView: View {
  @Environment(\.theme) private var theme
  public let store: StoreOf<OnboardingFeature>

  private let logBottomAnchorID = "onboarding.install-log.bottom"

  public init(store: StoreOf<OnboardingFeature>) {
    self.store = store
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: theme.spacing.xLarge) {
      header
      statusSection
      actionSection
      installLogViewer
      Spacer(minLength: .zero)
    }
    .padding(theme.spacing.xLarge)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .background(theme.color.background.base)
    .onAppear {
      send(.onAppear)
    }
  }

  private var header: some View {
    VStack(alignment: .leading, spacing: theme.spacing.small) {
      Text("시뮬레이터 환경 설정")
        .typography(theme.typography.title.large)
        .foregroundStyle(theme.color.foreground.primary)

      Text("Xcode와 시뮬레이터 환경을 확인하고 필요한 항목을 설치하세요.")
        .typography(theme.typography.body.large)
        .foregroundStyle(theme.color.foreground.secondary)
    }
  }

  private var statusSection: some View {
    VStack(alignment: .leading, spacing: theme.spacing.medium) {
      statusRow(title: "Xcode", isReady: store.environmentStatus?.isXcodeInstalled)
      statusRow(title: "Device Hub 또는 Simulator", isReady: store.environmentStatus?.isSimulatorAppAvailable)
      statusRow(title: "simctl", isReady: store.environmentStatus?.isSimctlAvailable)

      if let status = store.environmentStatus {
        Text(status.detailMessage)
          .typography(theme.typography.body.small)
          .foregroundStyle(status.isReady ? theme.color.foreground.positive.normal : theme.color.foreground.warning
            .strong)
      }

      if let message = store.installErrorMessage {
        Text(message)
          .typography(theme.typography.body.small)
          .foregroundStyle(theme.color.foreground.critical.normal)
      }
    }
    .cardContainer()
  }

  private var actionSection: some View {
    HStack(spacing: theme.spacing.medium) {
      Button(action: {
        send(.installTapped)
      }) {
        Text(store.isInstalling ? "설치 중..." : installButtonTitle)
      }
      .buttonStyle(.brian(.solid))
      .buttonTone(.brand)
      .buttonSize(.small)
      .disabled(store.isInstalling || store.isChecking)

      Button(action: {
        send(.recheckTapped)
      }) {
        Text("다시 확인")
      }
      .buttonStyle(.brian(.weak))
      .buttonSize(.small)
      .disabled(store.isInstalling)

      Button(action: {
        send(.clearLogsTapped)
      }) {
        Label("로그 지우기", systemImage: "trash")
      }
      .buttonStyle(.brian(.weak))
      .buttonSize(.small)
      .disabled(store.installLogs.isEmpty)

      if store.isChecking {
        BrianLoadingSpinner(size: theme.spacing.large)
          .foregroundStyle(theme.color.foreground.brand.normal)
          .accessibilityLabel("설치 상태 확인 중")
      }

      Spacer(minLength: .zero)
    }
  }

  private var installLogViewer: some View {
    ScrollViewReader { proxy in
      ScrollView {
        LazyVStack(alignment: .leading, spacing: theme.spacing.xSmall) {
          if store.installLogs.isEmpty {
            Text("설치 로그가 여기에 표시됩니다.")
              .typography(theme.typography.body.large)
              .foregroundStyle(theme.color.foreground.secondary)
              .frame(maxWidth: .infinity, alignment: .leading)
              .padding(.vertical, theme.spacing.small)
          }

          ForEach(Array(store.installLogs.enumerated()), id: \.offset) { index, line in
            Text(line)
              .font(theme.typography.body.small.font.monospaced())
              .foregroundStyle(theme.color.foreground.primary)
              .frame(maxWidth: .infinity, alignment: .leading)
              .textSelection(.enabled)
              .id(index)
          }

          Color.clear
            .frame(height: 1)
            .id(logBottomAnchorID)

          Color.clear
            .frame(height: 0)
            .id(logScrollObserverID)
            .onAppear {
              scrollToBottom(proxy, animated: store.installLogs.isEmpty == false)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .onAppear {
        scrollToBottom(proxy, animated: false)
      }
    }
    .frame(minHeight: 240, maxHeight: 320)
    .cardContainer()
  }

  private struct LogScrollObserverID: Hashable {
    let count: Int
    let first: String?
    let last: String?
  }

  private var logScrollObserverID: LogScrollObserverID {
    LogScrollObserverID(
      count: store.installLogs.count,
      first: store.installLogs.first,
      last: store.installLogs.last
    )
  }

  private var installButtonTitle: String {
    if store.environmentStatus?.isXcodeInstalled == false {
      return "Xcode 설치"
    }
    return "iOS 플랫폼 설치"
  }

  private func statusRow(title: String, isReady: Bool?) -> some View {
    HStack(spacing: theme.spacing.small) {
      Text(title)
        .typography(theme.typography.body.large)
        .foregroundStyle(theme.color.foreground.primary)

      Spacer(minLength: .zero)

      if let isReady {
        BrianBadge(title: isReady ? "완료" : "필요")
          .badgeTone(isReady ? .positive : .warning)
      } else {
        BrianBadge(title: "확인 중")
      }
    }
  }

  private func scrollToBottom(_ proxy: ScrollViewProxy, animated: Bool) {
    DispatchQueue.main.async {
      if animated {
        withAnimation(.easeOut(duration: 0.2)) {
          proxy.scrollTo(logBottomAnchorID, anchor: .bottom)
        }
      } else {
        proxy.scrollTo(logBottomAnchorID, anchor: .bottom)
      }
    }
  }
}
