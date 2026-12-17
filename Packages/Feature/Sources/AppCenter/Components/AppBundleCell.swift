import FeatureCore
import SwiftUI

struct AppBundleCell: View {
  @Environment(\.theme) private var theme
  @State private var showsHistory = false
  let entry: AppLibrary.Entry
  let device: AppLibrary.Device?
  let deviceMissing: Bool
  let fileError: String?
  let stage: AppCenterFeature.Progress.Stage?
  let isBusy: Bool
  let showsLogs: Bool
  let action: (AppCenterFeature.Action.View) -> Void

  private var bundle: AppBundle { entry.bundle }

  var body: some View {
    VStack(alignment: .leading, spacing: theme.spacing.medium) {
      HStack(spacing: theme.spacing.small) {
        Image(
          nsImage: bundle.iconData.flatMap(NSImage.init(data:)) ?? NSWorkspace.shared.icon(forFile: bundle.url.path)
        )
        .resizable()
        .frame(width: theme.spacing.xxLarge * 2, height: theme.spacing.xxLarge * 2)

        VStack(alignment: .leading, spacing: theme.spacing.xSmall) {
          Text(bundle.name)
            .typography(theme.typography.label.large)
            .lineLimit(1)
            .help(bundle.id)
          BrianBadge(title: bundle.platform == .ios ? "iOS" : "Android")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Button {
          action(.favoriteTapped(entry.id))
        } label: {
          Label(entry.isFavorite ? "즐겨찾기 해제" : "즐겨찾기", systemImage: entry.isFavorite ? "star.fill" : "star")
            .labelStyle(.iconOnly)
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        menu
      }

      VStack(alignment: .leading, spacing: theme.spacing.xSmall) {
        Text(versionTitle(bundle.version, bundle.buildNumber))
        Text(bundle.url.lastPathComponent)
          .truncationMode(.middle)
          .help(bundle.url.path)
        if let launch = entry.history.first {
          Text("최근 실행 \(launch.date.formatted(date: .abbreviated, time: .shortened))")
        } else {
          Text("실행 이력 없음")
        }
      }
      .lineLimit(1)
      .typography(theme.typography.body.small)
      .foregroundStyle(theme.color.foreground.secondary)

      if let fileError {
        Text(fileError)
          .typography(theme.typography.body.small)
        Button("파일 다시 선택") {
          action(.replaceTapped(entry.id))
        }
        .buttonStyle(.brian(.weak))
        .disabled(isBusy)
      }

      Button {
        action(.deviceTapped(entry.id))
      } label: {
        HStack {
          Text(deviceMissing ? "기기를 다시 선택해 주세요" : device?.name ?? "기기를 선택해 주세요")
            .lineLimit(1)
            .truncationMode(.middle)
            .frame(maxWidth: .infinity, alignment: .leading)
          Image(systemName: "chevron.down")
        }
      }
      .buttonStyle(.brian(.weak))
      .buttonSize(.small)
      .disabled(isBusy)

      if let stage {
        HStack {
          if stage.isActive {
            ProgressView().controlSize(.small)
          }
          Text(stage.title)
            .typography(theme.typography.body.small)
            .textSelection(.enabled)
        }
      }
      HStack {
        Button {
          action(.installTapped(entry.id))
        } label: {
          Text("설치 및 실행").frame(maxWidth: .infinity)
        }
        .buttonStyle(.brian(.solid))
        .buttonTone(.brand)
        .disabled(isBusy || device == nil || deviceMissing || fileError != nil)
        if showsLogs {
          Button("로그 보기") {
            action(.logsTapped)
          }
          .buttonStyle(.brian(.weak))
          .disabled(isBusy)
        }
      }
      .buttonSize(.small)
    }
    .cardContainer()
  }

  private var menu: some View {
    Menu {
      Button("실행 이력") {
        showsHistory = true
      }
      Button("Finder에서 보기") {
        action(.revealTapped(entry.id))
      }
      Button("파일 다시 선택") {
        action(.replaceTapped(entry.id))
      }
      Divider()
      Button("보관함에서 제거", role: .destructive) {
        action(.removeTapped(entry.id))
      }
    } label: {
      Label("빌드 관리", systemImage: "ellipsis.circle")
        .labelStyle(.iconOnly)
    }
    .menuStyle(.borderlessButton)
    .menuIndicator(.hidden)
    .fixedSize()
    .disabled(isBusy)
    .popover(isPresented: $showsHistory) {
      VStack(alignment: .leading, spacing: theme.spacing.medium) {
        Text("최근 실행 이력").typography(theme.typography.label.large)
        if entry.history.isEmpty {
          Text("아직 실행한 적이 없습니다.")
        }
        ForEach(entry.history.indices, id: \.self) { index in
          let launch = entry.history[index]
          VStack(alignment: .leading, spacing: theme.spacing.xSmall) {
            Text("\(launch.date.formatted()) · \(launch.device.name)")
              .help(launch.device.id)
            Text(versionTitle(launch.version, launch.buildNumber))
              .foregroundStyle(theme.color.foreground.secondary)
          }
          .typography(theme.typography.body.small)
        }
      }
      .padding(theme.spacing.large)
    }
  }

  private func versionTitle(_ version: String?, _ build: String?) -> String {
    "버전 \(version ?? "미확인") · 빌드 \(build ?? "미확인")"
  }
}
