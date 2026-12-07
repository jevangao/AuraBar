import SwiftUI

/// 点击胶囊后展开的精致液态玻璃控制面板
public struct ControlPanelView: View {
    @Bindable public var state: AppState
    public var onDismiss: () -> Void
    public var onQuit: () -> Void

    @State private var isDraggingSeek = false
    @State private var dragSeekValue: Double = 0
    @State private var showAudioDevices = false

    public init(
        state: AppState,
        onDismiss: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.state = state
        self.onDismiss = onDismiss
        self.onQuit = onQuit
    }

    public var body: some View {
        VStack(spacing: 12) {
            headerBar
            nowPlayingSection
            lyricsPreviewCard
            volumeAndDevicesCard
            footerControls
        }
        .padding(14)
        .frame(width: 348)
        .background(
            ZStack {
                VisualEffectGlassView(material: .popover, blendingMode: .behindWindow)
                LinearGradient(
                    colors: [
                        state.accentColor.opacity(0.14),
                        Color.black.opacity(0.28)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
        )
    }

    // MARK: - 顶部：来源标识 + 双形态热切换

    private var headerBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: state.mediaAggregator.currentSnapshot?.source.symbolName ?? "music.note")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(state.accentColor)
                Text(state.mediaAggregator.currentSnapshot?.source.displayName ?? "Apple Music")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
            }

            Spacer()

            // 菜单栏模式 <-> 悬浮模式 一键热切换
            HStack(spacing: 2) {
                ForEach(DisplayMode.allCases, id: \.self) { mode in
                    Button {
                        state.switchDisplayMode(to: mode)
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: mode.symbolName)
                                .font(.system(size: 10))
                            Text(mode.shortTitle)
                                .font(.system(size: 10.5, weight: .medium))
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(
                            Capsule().fill(
                                state.displayMode == mode
                                    ? state.accentColor.opacity(0.85)
                                    : Color.clear
                            )
                        )
                        .foregroundStyle(state.displayMode == mode ? .white : .white.opacity(0.68))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(2)
            .background(Capsule().fill(Color.white.opacity(0.1)))

            if state.displayMode == .floating && state.floatingAnchor == .freePosition {
                Button {
                    state.snapFloatingToMenuBarCenter()
                } label: {
                    Image(systemName: "arrow.up.to.line.compact")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(5)
                        .background(Circle().fill(Color.white.opacity(0.12)))
                }
                .buttonStyle(.plain)
                .help("居中吸附回顶部菜单栏")
            }
        }
    }

    // MARK: - 正在播放卡片 + 进度条 + 播控

    private var nowPlayingSection: some View {
        let track = state.mediaAggregator.currentSnapshot
        let isPlaying = track?.state == .playing
        let duration = max(1, track?.duration ?? 1)
        let currentPos = isDraggingSeek ? dragSeekValue : state.mediaAggregator.interpolatedPosition

        return VStack(spacing: 10) {
            HStack(spacing: 12) {
                // 专辑大封面
                Group {
                    if let img = state.mediaAggregator.artworkImage {
                        Image(nsImage: img)
                            .resizable()
                            .scaledToFill()
                    } else {
                        LinearGradient(
                            colors: [state.accentColor, state.accentColor.opacity(0.45)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .overlay(
                            Image(systemName: "music.note")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.9))
                        )
                    }
                }
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.8)
                )
                .shadow(color: state.accentColor.opacity(0.32), radius: 8, y: 3)

                VStack(alignment: .leading, spacing: 3) {
                    Text(track?.title ?? "未在播放音乐")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(track?.artist.isEmpty == false ? (track?.artist ?? "") : "打开 Apple Music 开始播放")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.74))
                        .lineLimit(1)

                    if let album = track?.album, !album.isEmpty {
                        Text(album)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.48))
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 0)
            }

            // 进度条
            if let track, track.isActive, track.duration > 0 {
                VStack(spacing: 4) {
                    Slider(
                        value: Binding(
                            get: { min(duration, max(0, currentPos)) },
                            set: { newValue in
                                isDraggingSeek = true
                                dragSeekValue = newValue
                            }
                        ),
                        in: 0...duration,
                        onEditingChanged: { editing in
                            if !editing {
                                state.mediaAggregator.seek(to: dragSeekValue)
                                isDraggingSeek = false
                            }
                        }
                    )
                    .tint(state.accentColor)
                    .controlSize(.mini)

                    HStack {
                        Text(formatTime(currentPos))
                        Spacer()
                        Text(formatTime(track.duration))
                    }
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.55))
                }
            }

            // 播放控制按钮
            HStack(spacing: 28) {
                Button {
                    state.mediaAggregator.previousTrack()
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.88))
                }
                .buttonStyle(.plain)

                Button {
                    state.mediaAggregator.togglePlayPause()
                } label: {
                    Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Button {
                    state.mediaAggregator.nextTrack()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.88))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 2)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.08))
        )
    }

    // MARK: - 实时歌词预览 + 时间偏移微调

    private var lyricsPreviewCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("实时歌词", systemImage: "quote.bubble")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.75))

                Spacer()

                // 偏移微调工具条
                HStack(spacing: 4) {
                    Button("-0.2s") { state.lyricsEngine.adjustOffset(by: -0.2) }
                        .buttonStyle(MiniPillButtonStyle())
                    Button(offsetLabel) { state.lyricsEngine.resetOffset() }
                        .buttonStyle(MiniPillButtonStyle())
                        .help("点击重置歌词时间偏移")
                    Button("+0.2s") { state.lyricsEngine.adjustOffset(by: 0.2) }
                        .buttonStyle(MiniPillButtonStyle())

                    Button {
                        state.lyricsEngine.reloadCurrentTrack(snapshot: state.mediaAggregator.currentSnapshot)
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .buttonStyle(MiniPillButtonStyle())
                    .help("重新拉取当前曲目歌词")
                }
            }

            Group {
                switch state.lyricsEngine.status {
                case .idle:
                    Text("播放歌曲后将自动匹配逐字/滚动歌词")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white.opacity(0.5))
                case .loading:
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.mini)
                        Text("正在从 LRCLIB 匹配同步歌词…")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.68))
                    }
                case .instrumental:
                    Text("纯音乐，请静心欣赏")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))
                case .notFound:
                    Text("暂未找到该曲目的同步歌词")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white.opacity(0.5))
                case .loaded:
                    if let current = state.lyricsEngine.currentLine {
                        VStack(alignment: .leading, spacing: 4) {
                            KaraokeCapsuleLyricText(
                                text: current.text,
                                progress: state.lyricsEngine.currentLineProgress,
                                highlightColor: .white,
                                accentColor: state.accentColor
                            )
                            if state.showTranslation, let trans = current.translation, !trans.isEmpty {
                                Text(trans)
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.72))
                                    .lineLimit(1)
                            }
                            if let next = state.lyricsEngine.nextLine {
                                Text(next.text)
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.42))
                                    .lineLimit(1)
                            }
                        }
                    } else if let first = state.lyricsEngine.document?.lines.first {
                        Text(first.text)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.65))
                            .lineLimit(2)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.07))
        )
    }

    private var offsetLabel: String {
        let v = state.lyricsEngine.timeOffset
        if abs(v) < 0.05 { return "0.0s" }
        return String(format: "%+.1fs", v)
    }

    // MARK: - 音量控制 + CoreAudio 音频输出设备一键切换

    private var volumeAndDevicesCard: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    state.audioManager.toggleMute()
                } label: {
                    Image(systemName: state.audioManager.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(width: 22)
                }
                .buttonStyle(.plain)

                Slider(
                    value: Binding(
                        get: { Double(state.audioManager.isMuted ? 0 : state.audioManager.volume) },
                        set: { state.audioManager.setVolume(Float($0)) }
                    ),
                    in: 0...1
                )
                .tint(state.accentColor)
                .controlSize(.small)
                .disabled(!state.audioManager.canAdjustVolume)

                Text("\(Int(round((state.audioManager.isMuted ? 0 : state.audioManager.volume) * 100)))%")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 34, alignment: .trailing)
            }

            Divider().overlay(Color.white.opacity(0.1))

            // 音频输出设备折叠/展开选择器
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showAudioDevices.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: state.audioManager.currentOutputDevice?.symbolName ?? "speaker.wave.2")
                        .font(.system(size: 11.5))
                        .foregroundStyle(state.accentColor)
                    Text(state.audioManager.currentOutputDevice?.name ?? "系统默认输出")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)
                    Spacer()
                    Text("切换设备")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.55))
                    Image(systemName: showAudioDevices ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showAudioDevices {
                VStack(spacing: 4) {
                    ForEach(state.audioManager.outputDevices) { device in
                        Button {
                            state.audioManager.setDefaultOutputDevice(device.id)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: device.symbolName)
                                    .font(.system(size: 11))
                                    .frame(width: 16)
                                Text(device.name)
                                    .font(.system(size: 11.5))
                                    .lineLimit(1)
                                Spacer()
                                if device.isDefault {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(state.accentColor)
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(device.isDefault ? Color.white.opacity(0.14) : Color.clear)
                            )
                            .foregroundStyle(.white.opacity(device.isDefault ? 1.0 : 0.78))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.07))
        )
    }

    // MARK: - 底部快捷设置（宽度、歌词开关、退出）

    private var footerControls: some View {
        HStack(spacing: 8) {
            // 胶囊宽度快捷切换
            HStack(spacing: 2) {
                ForEach(CapsuleWidthPreset.allCases, id: \.self) { preset in
                    Button(preset.title) {
                        state.capsuleWidthPreset = preset
                    }
                    .font(.system(size: 10, weight: .medium))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        Capsule().fill(
                            state.capsuleWidthPreset == preset
                                ? Color.white.opacity(0.22)
                                : Color.clear
                        )
                    )
                    .foregroundStyle(.white.opacity(state.capsuleWidthPreset == preset ? 1 : 0.6))
                    .buttonStyle(.plain)
                }
            }
            .padding(2)
            .background(Capsule().fill(Color.white.opacity(0.08)))

            Toggle(isOn: $state.showLyricsInCapsule) {
                Text("胶囊歌词")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.75))
            }
            .toggleStyle(.checkbox)

            Spacer()

            Button {
                onQuit()
            } label: {
                Image(systemName: "power")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.68))
                    .padding(5)
                    .background(Circle().fill(Color.white.opacity(0.1)))
            }
            .buttonStyle(.plain)
            .help("退出 AuraBar")
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

private struct MiniPillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .foregroundStyle(.white.opacity(configuration.isPressed ? 1.0 : 0.78))
            .padding(.horizontal, 6)
            .padding(.vertical, 2.5)
            .background(
                Capsule().fill(Color.white.opacity(configuration.isPressed ? 0.24 : 0.12))
            )
    }
}
