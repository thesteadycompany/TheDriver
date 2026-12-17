import FeatureCore
import Foundation
import SwiftUI

@ViewAction(for: DeviceLoggingFeature.self)
public struct DeviceLoggingView: View {
  @Environment(\.theme) private var theme
  public let store: StoreOf<DeviceLoggingFeature>

  private let bottomAnchorID = "device-logging.bottom"

  public init(store: StoreOf<DeviceLoggingFeature>) {
    self.store = store
  }

  public var body: some View {
    VStack(spacing: .zero) {
      if store.runningApp != nil {
        header
          .padding(.horizontal, theme.spacing.xLarge)
          .padding(.top, theme.spacing.xLarge)
          .padding(.bottom, theme.spacing.large)

        logViewer
          .padding(.horizontal, theme.spacing.xLarge)
          .padding(.bottom, theme.spacing.xLarge)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      } else {
        emptyState
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .padding(.horizontal, theme.spacing.xLarge)
          .padding(.vertical, theme.spacing.xxLarge)
      }
    }
    .onAppear {
      send(.onAppear)
    }
    .onDisappear {
      send(.onDisappear)
    }
    .background(theme.color.background.base)
  }

  private var header: some View {
    Group {
      if let runningApp = store.runningApp {
        VStack(alignment: .leading, spacing: theme.spacing.large) {
          HStack(alignment: .top, spacing: theme.spacing.large) {
            VStack(alignment: .leading, spacing: theme.spacing.xSmall) {
              Text(runningApp.displayName)
                .typography(theme.typography.title.medium)
                .foregroundStyle(theme.color.foreground.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(2)

              Text("기기 ID: \(runningApp.deviceId)")
                .typography(theme.typography.body.small)
                .foregroundStyle(theme.color.foreground.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
            }

            streamingStatus
          }

          HStack(spacing: theme.spacing.medium) {
            Button {
              send(.cancelTapped)
            } label: {
              Label("취소", systemImage: "xmark")
            }
            .buttonStyle(.brian(.weak))
            .buttonSize(.small)
            .buttonTone(.critical)
            .disabled(store.isPaused)

            Button {
              send(.clearTapped)
            } label: {
              Label("지우기", systemImage: "trash")
            }
            .buttonStyle(.brian(.weak))
            .buttonSize(.small)
            .disabled(store.logLines.isEmpty)

            Spacer(minLength: .zero)
          }

          HStack(spacing: theme.spacing.small) {
            BrianTextField(
              title: "",
              text: Binding(
                get: { store.searchInput },
                set: { send(.searchQueryChanged($0)) }
              ),
              placeholder: "로그 검색"
            )
            .textFieldSize(.medium)
            .accessibilityLabel("로그 검색")

            Button {
              send(.searchSubmitted)
            } label: {
              Image(systemName: "chevron.up")
            }
            .buttonStyle(.brian(.weak, shape: .circle))
            .buttonSize(.small)
            .disabled(store.matchedLineIndices.isEmpty)
            .accessibilityLabel("이전 검색 결과")

            Button {
              send(.searchPreviousTapped)
            } label: {
              Image(systemName: "chevron.down")
            }
            .buttonStyle(.brian(.weak, shape: .circle))
            .buttonSize(.small)
            .disabled(store.matchedLineIndices.isEmpty)
            .accessibilityLabel("다음 검색 결과")
          }

          if store.searchQuery.isEmpty == false {
            Text(searchMatchStatusText)
              .typography(theme.typography.body.small)
              .foregroundStyle(theme.color.foreground.secondary)
          }
        }
        .cardContainer()
      }
    }
  }

  private var streamingStatus: some View {
    BrianBadge(title: statusModel.title, systemImage: "circle.fill")
      .badgeTone(statusModel.tone)
      .transaction { transaction in
        transaction.animation = .easeInOut(duration: 0.2)
      }
  }

  private var logViewer: some View {
    ScrollViewReader { proxy in
      ScrollView {
        LazyVStack(alignment: .leading, spacing: theme.spacing.xSmall) {
          if store.logLines.isEmpty {
            Text(store.isPaused ? "로그 일시 정지됨." : "로그 대기 중...")
              .typography(theme.typography.body.large)
              .foregroundStyle(theme.color.foreground.secondary)
              .frame(maxWidth: .infinity, alignment: .leading)
              .padding(.vertical, theme.spacing.small)
          }

          ForEach(Array(store.logLines.enumerated()), id: \.offset) { index, line in
            Text(
              highlightedLogLine(
                line,
                query: store.searchQuery,
                isCurrentMatch: index == store.currentMatchedLineIndex
              )
            )
            .font(theme.typography.body.small.font.monospaced())
            .foregroundStyle(theme.color.foreground.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
            .id(index)
          }

          Color.clear
            .frame(height: 1)
            .id(bottomAnchorID)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .onAppear {
        scrollForCurrentState(proxy, animated: false)
      }
      .onChange(of: store.currentMatchedLineIndex) { _, _ in
        scrollForCurrentState(proxy, animated: true)
      }
      .onChange(of: store.searchNavigationTick) { _, _ in
        scrollForCurrentState(proxy, animated: true)
      }
      .onChange(of: store.searchQuery) { _, _ in
        scrollForCurrentState(proxy, animated: true)
      }
      .onChange(of: store.logLines.count) { _, _ in
        scrollForCurrentState(proxy, animated: true)
      }
    }
    .cardContainer()
  }

  private func highlightedLogLine(
    _ line: String,
    query: String,
    isCurrentMatch: Bool
  ) -> AttributedString {
    var attributed = AttributedString(line)
    guard query.isEmpty == false else {
      return attributed
    }

    var searchRange = line.startIndex..<line.endIndex
    while
      let matchedRange = line.range(
        of: query,
        options: [.caseInsensitive, .diacriticInsensitive],
        range: searchRange,
        locale: .current
      )
    {
      if let attributedRange = Range(matchedRange, in: attributed) {
        attributed[attributedRange].backgroundColor =
          isCurrentMatch
            ? theme.color.background.warning.solid.normal.opacity(0.45)
            : theme.color.background.informative.weak.normal
      }

      searchRange = matchedRange.upperBound..<line.endIndex
      if searchRange.isEmpty {
        break
      }
    }

    return attributed
  }

  private var searchMatchStatusText: String {
    let matchedCount = store.matchedLineIndices.count
    guard matchedCount > 0 else {
      return "일치 0개"
    }

    if
      let currentMatchPointer = store.currentMatchPointer,
      store.matchedLineIndices.indices.contains(currentMatchPointer)
    {
      let bottomUpPosition = matchedCount - currentMatchPointer
      return "현재 \(bottomUpPosition)/\(matchedCount) · 일치 \(matchedCount)개"
    }

    return "일치 \(matchedCount)개"
  }

  private var emptyState: some View {
    VStack(spacing: theme.spacing.large) {
      Image(systemName: "waveform")
        .typography(theme.typography.display.large)
        .foregroundStyle(theme.color.foreground.secondary)

      Text("실행 중인 앱이 없습니다")
        .typography(theme.typography.title.medium)
        .foregroundStyle(theme.color.foreground.primary)

      Text("AppCenter에서 앱을 실행하면 여기에 고정되고 로그가 스트리밍됩니다.")
        .typography(theme.typography.body.large)
        .foregroundStyle(theme.color.foreground.secondary)
        .multilineTextAlignment(.center)
        .frame(maxWidth: 420)
    }
  }

  private struct StatusModel: Equatable {
    let title: String
    let tone: BrianBadgeProperty.Tone
  }

  private var statusModel: StatusModel {
    if store.isPaused {
      return StatusModel(title: "일시 정지", tone: .warning)
    }
    if store.isLogging {
      return StatusModel(title: "스트리밍 중", tone: .positive)
    }
    return StatusModel(title: "중지됨", tone: .neutral)
  }

  private func scrollForCurrentState(_ proxy: ScrollViewProxy, animated: Bool) {
    if store.searchQuery.isEmpty == false, let currentMatchedLineIndex = store.currentMatchedLineIndex {
      scrollToMatch(proxy, index: currentMatchedLineIndex, animated: animated)
      return
    }

    if store.searchQuery.isEmpty {
      scrollToBottom(proxy, animated: animated)
    }
  }

  private func scrollToMatch(_ proxy: ScrollViewProxy, index: Int, animated: Bool) {
    DispatchQueue.main.async {
      if animated {
        withAnimation(.easeOut(duration: 0.2)) {
          proxy.scrollTo(index, anchor: .center)
        }
      } else {
        proxy.scrollTo(index, anchor: .center)
      }
    }
  }

  private func scrollToBottom(_ proxy: ScrollViewProxy, animated: Bool) {
    DispatchQueue.main.async {
      if animated {
        withAnimation(.easeOut(duration: 0.2)) {
          proxy.scrollTo(bottomAnchorID, anchor: .bottom)
        }
      } else {
        proxy.scrollTo(bottomAnchorID, anchor: .bottom)
      }
    }
  }
}
