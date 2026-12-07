import SwiftUI

/// AuraBar 核心音乐胶囊视图（菜单栏模式与悬浮模式共用同一 SwiftUI 组件）
public struct CapsuleView: View {
    @Bindable public var state: AppState
    public let isFloatingHost: Bool

    public init(state: AppState, isFloatingHost: Bool) {
        self.state = state
        self.isFloatingHost = isFloatingHost
    }

    private var capsuleHeight: CGFloat {
        isFloatingHost ? 26 : 22
    }

    private var snapshot: MediaSnapshot? {
        state.mediaAggregator.currentSnapshot
    }

    private var isPlaying: Bool {
        snapshot?.state == .playing
    }

    public var body: some View {
        ZStack {
            capsuleBackground

            // 光学水波物理层（滚轮调音量或播放氛围光）
            WaterWaveCanvas(
                level: state.audioManager.isMuted ? 0 : Double(state.audioManager.volume),
                isVolumeActive: state.isShowingVolumeOverlay,
                isPlaying: isPlaying,
                accentColor: state.accentColor,
                pulseToken: state.volumePulseToken,
                lastDelta: state.lastVolumeDelta
            )

            // 前景内容层
            Group {
                if state.isShowingVolumeOverlay {
                    volumeContent
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                } else if let track = snapshot, track.isActive {
                    playingContent(track: track)
                        .transition(.opacity)
                } else {
                    idleContent
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, isFloatingHost ? 8 : 6)
        }
        .frame(width: state.capsuleWidthPreset.width, height: capsuleHeight)
        .clipShape(Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(state.isHoveringCapsule ? 0.42 : 0.24),
                            Color.white.opacity(0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        )
        .shadow(
            color: isFloatingHost ? Color.black.opacity(0.28) : Color.clear,
            radius: isFloatingHost ? 8 : 0,
            x: 0,
            y: isFloatingHost ? 2 : 0
        )
        .scaleEffect(state.isHoveringCapsule ? 1.012 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: state.isHoveringCapsule)
        .animation(.easeInOut(duration: 0.22), value: state.isShowingVolumeOverlay)
    }

    // MARK: - 液态玻璃底色

    @ViewBuilder
    private var capsuleBackground: some View {
        if isFloatingHost {
            ZStack {
                VisualEffectGlassView(material: .hudWindow, blendingMode: .behindWindow)
                Color.black.opacity(0.32)
            }
        } else {
            ZStack {
                VisualEffectGlassView(material: .popover, blendingMode: .withinWindow)
                Color.primary.opacity(0.08)
            }
        }
    }

    // MARK: - 1. 音量水波反馈态

    private var volumeContent: some View {
        let pct = Int(round((state.audioManager.isMuted ? 0 : state.audioManager.volume) * 100))
        return HStack(spacing: 6) {
            Image(systemName: volumeSymbolName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 16)

            Text(state.audioManager.isMuted ? "已静音" : "音量 \(pct)%")
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)

            Spacer(minLength: 4)

            if let device = state.audioManager.currentOutputDevice {
                HStack(spacing: 3) {
                    Image(systemName: device.symbolName)
                        .font(.system(size: 10))
                    Text(device.name)
                        .font(.system(size: 10.5, weight: .medium))
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .foregroundStyle(.white.opacity(0.82))
                .frame(maxWidth: 110, alignment: .trailing)
            }
        }
        .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
    }

    private var volumeSymbolName: String {
        if state.audioManager.isMuted || state.audioManager.volume <= 0.01 {
            return "speaker.slash.fill"
        } else if state.audioManager.volume < 0.35 {
            return "speaker.wave.1.fill"
        } else if state.audioManager.volume < 0.7 {
            return "speaker.wave.2.fill"
        } else {
            return "speaker.wave.3.fill"
        }
    }

    // MARK: - 2. 正在播放 / 实时逐字歌词态

    private func playingContent(track: MediaSnapshot) -> some View {
        HStack(spacing: 7) {
            artworkThumbnail

            // 中间文本区：优先显示实时逐字高亮歌词，否则显示歌名与歌手
            Group {
                if state.showLyricsInCapsule,
                   let line = state.lyricsEngine.currentLine,
                   !line.text.isEmpty {
                    KaraokeCapsuleLyricText(
                        text: line.text,
                        progress: state.lyricsEngine.currentLineProgress,
                        highlightColor: isFloatingHost ? .white : .primary,
                        accentColor: state.accentColor
                    )
                } else {
                    HStack(spacing: 4) {
                        Text(track.title)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(primaryTextColor)
                            .lineLimit(1)

                        if !track.artist.isEmpty {
                            Text("· \(track.artist)")
                                .font(.system(size: 11, weight: .regular))
                                .foregroundStyle(secondaryTextColor)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // 右侧迷你音频律动柱
            MiniEqualizerBars(isPlaying: isPlaying, accentColor: state.accentColor)
                .frame(width: 14, height: 11)
        }
    }

    private var artworkThumbnail: some View {
        let size: CGFloat = isFloatingHost ? 18 : 16
        return Group {
            if let nsImage = state.mediaAggregator.artworkImage {
                Image(nsImage: nsImage)
                    .resizable()
                    .scaledToFill()
            } else {
                LinearGradient(
                    colors: [state.accentColor, state.accentColor.opacity(0.55)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .overlay(
                    Image(systemName: "music.note")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                )
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.5)
        )
    }

    // MARK: - 3. 空闲待机态

    private var idleContent: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(state.accentColor.gradient)
                .frame(width: 7, height: 7)

            Text("AuraBar")
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .foregroundStyle(primaryTextColor)

            Text("· Apple Music 待机")
                .font(.system(size: 10.5))
                .foregroundStyle(secondaryTextColor)
                .lineLimit(1)

            Spacer(minLength: 0)

            Image(systemName: state.displayMode.symbolName)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(secondaryTextColor)
        }
    }

    private var primaryTextColor: Color {
        isFloatingHost ? .white : .primary
    }

    private var secondaryTextColor: Color {
        isFloatingHost ? .white.opacity(0.68) : .secondary
    }
}

/// 逐字扫光高亮歌词组件（通过双层文字 + 宽度遮罩实现流畅的卡拉 OK 填充）
struct KaraokeCapsuleLyricText: View {
    let text: String
    let progress: Double
    let highlightColor: Color
    let accentColor: Color

    var body: some View {
        let clamped = min(1.0, max(0.0, progress))
        Text(text)
            .font(.system(size: 11.5, weight: .semibold))
            .lineLimit(1)
            .truncationMode(.tail)
            .foregroundStyle(highlightColor.opacity(0.42))
            .overlay(alignment: .leading) {
                GeometryReader { geo in
                    Text(text)
                        .font(.system(size: 11.5, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [highlightColor, highlightColor, accentColor.opacity(0.95)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width, alignment: .leading)
                        .mask(alignment: .leading) {
                            Rectangle()
                                .frame(width: geo.size.width * clamped)
                        }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 迷你三柱声波动画
struct MiniEqualizerBars: View {
    let isPlaying: Bool
    let accentColor: Color

    var body: some View {
        TimelineView(.animation(minimumInterval: isPlaying ? (1.0 / 24.0) : 1.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<3, id: \.self) { idx in
                    let h = barHeight(index: idx, time: t)
                    Capsule()
                        .fill(isPlaying ? accentColor : Color.secondary.opacity(0.45))
                        .frame(width: 2.5, height: h)
                }
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
    }

    private func barHeight(index: Int, time: TimeInterval) -> CGFloat {
        guard isPlaying else { return 3 }
        let speed = 5.5 + Double(index) * 1.4
        let phase = Double(index) * 1.7
        let normalized = (sin(time * speed + phase) + 1.0) * 0.5
        return CGFloat(3.0 + normalized * 7.5)
    }
}

/// 原生 AppKit NSVisualEffectView 封装（用于液态玻璃毛玻璃背景）
public struct VisualEffectGlassView: NSViewRepresentable {
    public let material: NSVisualEffectView.Material
    public let blendingMode: NSVisualEffectView.BlendingMode

    public init(
        material: NSVisualEffectView.Material = .hudWindow,
        blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    ) {
        self.material = material
        self.blendingMode = blendingMode
    }

    public func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.wantsLayer = true
        return view
    }

    public func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = .active
    }
}
