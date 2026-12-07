import AppKit
import SwiftUI

// MARK: - 统一视觉设计系统（4 张海报共用同一套配色、字体、画布与演示曲目）

enum DemoArtworkStyle {
    case gemStarlight    // 邓紫棋《光年之外》星海蓝紫光轨封面
    case taylorFearless  // Taylor Swift《Fearless / Love Story》鎏金星光封面
}

enum PosterTheme {
    static let canvasSize = CGSize(width: 1440, height: 810) // @2x => 2880 x 1620 Retina PNG
    static let accent = Color(red: 0.30, green: 0.74, blue: 0.99)
    static let accentViolet = Color(red: 0.56, green: 0.44, blue: 0.98)
    static let accentGold = Color(red: 0.96, green: 0.76, blue: 0.42)
    static let accentCoral = Color(red: 0.97, green: 0.48, blue: 0.54)
    static let bgDeep = Color(red: 0.035, green: 0.052, blue: 0.095)
    static let bgMid = Color(red: 0.062, green: 0.092, blue: 0.165)

    // 演示曲目 A：中文代表 — 邓紫棋 G.E.M.《光年之外》
    static let gemTitle = "光年之外"
    static let gemArtist = "G.E.M. 邓紫棋"
    static let gemLyricHero = "也许未来遥远在光年之外"
    static let gemLyricMenu = "缘分让我们相遇乱世以外"

    // 演示曲目 B：英文双语代表 — Taylor Swift《Love Story (Taylor's Version)》
    static let taylorTitle = "Love Story (Taylor's Version)"
    static let taylorArtist = "Taylor Swift"
    static let taylorAlbum = "Fearless (Taylor's Version)"
    static let taylorLyricCapsule = "It's a love story, baby, just say \"Yes\""
    static let taylorLyricMain = "I love you and that's all I really know"
    static let taylorLyricTrans = "我爱你，这就是我唯一确定的事"
    static let taylorLyricNext = "It's a love story, baby, just say \"Yes\""
}

// MARK: - 统一背景画布与顶栏页眉

struct PosterFrame<Content: View>: View {
    let pageIndex: String
    let pageLabel: String
    let glowOffset: CGSize
    var brandSubtitle: String = "macOS 原生菜单栏音乐胶囊"
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            // 1. 严格约束在 1440x810 内的统一背景与极光光斑，防止撑爆外层布局裁切页眉
            ZStack {
                LinearGradient(
                    colors: [PosterTheme.bgDeep, PosterTheme.bgMid, PosterTheme.bgDeep],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [PosterTheme.accent.opacity(0.24), Color.clear],
                            center: .center,
                            startRadius: 20,
                            endRadius: 460
                        )
                    )
                    .frame(width: 920, height: 920)
                    .offset(x: -260 + glowOffset.width, y: -140 + glowOffset.height)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [PosterTheme.accentViolet.opacity(0.20), Color.clear],
                            center: .center,
                            startRadius: 20,
                            endRadius: 420
                        )
                    )
                    .frame(width: 840, height: 840)
                    .offset(x: 340 + glowOffset.width * 0.5, y: 180 + glowOffset.height * 0.5)

                Canvas { ctx, size in
                    let step: CGFloat = 32
                    var path = Path()
                    for x in stride(from: step, to: size.width, by: step) {
                        for y in stride(from: step, to: size.height, by: step) {
                            path.addEllipse(in: CGRect(x: x, y: y, width: 1.2, height: 1.2))
                        }
                    }
                    ctx.fill(path, with: .color(.white.opacity(0.045)))
                }
            }
            .frame(width: PosterTheme.canvasSize.width, height: PosterTheme.canvasSize.height)
            .clipped()

            // 2. 顶栏统一品牌标识 + 系列编号 + 主体内容（严格锁定在 1440x810 内）
            VStack(spacing: 0) {
                HStack {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [PosterTheme.accent, PosterTheme.accentViolet],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 26, height: 26)
                            Image(systemName: "waveform")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        Text("AuraBar")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("·")
                            .foregroundStyle(.white.opacity(0.35))
                        Text(brandSubtitle)
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.62))
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        Text(pageLabel)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.62))
                        Text(pageIndex)
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(PosterTheme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                Capsule().fill(PosterTheme.accent.opacity(0.14))
                            )
                            .overlay(
                                Capsule().strokeBorder(PosterTheme.accent.opacity(0.35), lineWidth: 0.8)
                            )
                    }
                }
                .padding(.horizontal, 64)
                .padding(.top, 30)
                .padding(.bottom, 14)

                content()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(width: PosterTheme.canvasSize.width, height: PosterTheme.canvasSize.height)
        }
        .frame(width: PosterTheme.canvasSize.width, height: PosterTheme.canvasSize.height)
        .clipped()
    }
}

// MARK: - 统一高清专辑封面组件

struct AlbumArtworkView: View {
    let size: CGFloat
    let cornerRadius: CGFloat
    var style: DemoArtworkStyle = .gemStarlight

    var body: some View {
        ZStack {
            switch style {
            case .gemStarlight:
                LinearGradient(
                    colors: [
                        Color(red: 0.08, green: 0.16, blue: 0.36),
                        Color(red: 0.22, green: 0.36, blue: 0.72),
                        Color(red: 0.62, green: 0.30, blue: 0.62)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(red: 0.55, green: 0.90, blue: 1.0).opacity(0.92), Color.clear],
                            center: .center,
                            startRadius: 1,
                            endRadius: size * 0.45
                        )
                    )
                    .frame(width: size * 0.78, height: size * 0.78)
                    .offset(x: size * 0.14, y: -size * 0.12)

                Circle()
                    .strokeBorder(Color.white.opacity(0.32), lineWidth: max(0.6, size * 0.025))
                    .frame(width: size * 0.68, height: size * 0.68)

                Circle()
                    .strokeBorder(PosterTheme.accentCoral.opacity(0.55), lineWidth: max(0.6, size * 0.02))
                    .frame(width: size * 0.42, height: size * 0.42)
                    .offset(x: -size * 0.06, y: size * 0.08)

                Image(systemName: "sparkles")
                    .font(.system(size: max(7, size * 0.28), weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))

            case .taylorFearless:
                LinearGradient(
                    colors: [
                        Color(red: 0.34, green: 0.22, blue: 0.12),
                        Color(red: 0.72, green: 0.50, blue: 0.24),
                        Color(red: 0.94, green: 0.76, blue: 0.44)
                    ],
                    startPoint: .bottomLeading,
                    endPoint: .topTrailing
                )
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(red: 1.0, green: 0.94, blue: 0.74).opacity(0.90), Color.clear],
                            center: .center,
                            startRadius: 1,
                            endRadius: size * 0.48
                        )
                    )
                    .frame(width: size * 0.82, height: size * 0.82)
                    .offset(x: size * 0.12, y: -size * 0.14)

                Circle()
                    .strokeBorder(Color.white.opacity(0.36), lineWidth: max(0.6, size * 0.025))
                    .frame(width: size * 0.64, height: size * 0.64)

                Image(systemName: "music.quarternote.3")
                    .font(.system(size: max(7, size * 0.28), weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(Color.white.opacity(0.28), lineWidth: 0.75)
        )
    }
}

// MARK: - 真实比例 AuraBar 胶囊组件（严格遵循代码内 22pt / 26pt 纤细比例）

enum CapsuleRenderMode {
    case lyrics(text: String, progress: Double, artwork: DemoArtworkStyle = .gemStarlight, accent: Color = PosterTheme.accent)
    case volume(level: Double, muted: Bool, deviceName: String)
}

struct RealAuraBarCapsule: View {
    let width: CGFloat
    let height: CGFloat
    let isFloating: Bool
    let mode: CapsuleRenderMode
    let scale: CGFloat

    init(
        width: CGFloat = 286,
        height: CGFloat = 22,
        isFloating: Bool = false,
        mode: CapsuleRenderMode = .lyrics(text: PosterTheme.gemLyricHero, progress: 0.64),
        scale: CGFloat = 1.0
    ) {
        self.width = width
        self.height = height
        self.isFloating = isFloating
        self.mode = mode
        self.scale = scale
    }

    var body: some View {
        ZStack {
            // 液态玻璃底色
            Capsule(style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.12, green: 0.16, blue: 0.25).opacity(isFloating ? 0.90 : 0.78),
                            Color(red: 0.08, green: 0.11, blue: 0.18).opacity(isFloating ? 0.94 : 0.84)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // 内部背景：水波或氛围光
            switch mode {
            case let .lyrics(_, _, _, accentColor):
                RadialGradient(
                    colors: [accentColor.opacity(0.26), Color.clear],
                    center: UnitPoint(x: 0.38, y: 0.5),
                    startRadius: 2,
                    endRadius: width * 0.45
                )
            case let .volume(level, muted, _):
                OpticalWaterWaveFill(level: muted ? 0 : level)
            }

            // 前景内容
            switch mode {
            case let .lyrics(lyricText, progress, artworkStyle, accentColor):
                HStack(spacing: 7) {
                    AlbumArtworkView(size: isFloating ? 17 : 15, cornerRadius: 4, style: artworkStyle)

                    // 逐字扫光高亮歌词
                    ZStack(alignment: .leading) {
                        Text(lyricText)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.42))
                            .lineLimit(1)
                        Text(lyricText)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.white, .white, accentColor],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .lineLimit(1)
                            .mask(alignment: .leading) {
                                GeometryReader { geo in
                                    Rectangle().frame(width: geo.size.width * progress)
                                }
                            }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // 三柱迷你声波
                    HStack(alignment: .bottom, spacing: 2) {
                        Capsule().fill(accentColor).frame(width: 2.3, height: 6)
                        Capsule().fill(accentColor).frame(width: 2.3, height: 10)
                        Capsule().fill(accentColor).frame(width: 2.3, height: 4.5)
                    }
                    .frame(width: 12, height: 11)
                }
                .padding(.horizontal, isFloating ? 8 : 6.5)

            case let .volume(level, muted, deviceName):
                HStack(spacing: 6) {
                    Image(systemName: muted ? "speaker.slash.fill" : (level < 0.35 ? "speaker.wave.1.fill" : (level < 0.7 ? "speaker.wave.2.fill" : "speaker.wave.3.fill")))
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 14)

                    Text(muted ? "已静音" : "音量 \(Int(round(level * 100)))%")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)

                    Spacer(minLength: 4)

                    HStack(spacing: 3) {
                        Image(systemName: "airpodspro")
                            .font(.system(size: 9.5))
                        Text(deviceName)
                            .font(.system(size: 10, weight: .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(.white.opacity(0.84))
                }
                .padding(.horizontal, 9)
                .shadow(color: .black.opacity(0.35), radius: 1.5, y: 0.5)
            }
        }
        .frame(width: width, height: height)
        .clipShape(Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.38), .white.opacity(0.10)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.85
                )
        )
        .shadow(
            color: isFloating ? .black.opacity(0.45) : .clear,
            radius: isFloating ? 14 : 0,
            x: 0,
            y: isFloating ? 5 : 0
        )
        .scaleEffect(scale)
        .frame(width: width * scale, height: height * scale)
    }
}

/// 真实复刻 WaterWaveCanvas 的双层光学水波 + 波峰高光折射水线
struct OpticalWaterWaveFill: View {
    let level: Double

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            guard level > 0.01, w > 1, h > 1 else { return }

            let fillWidth = max(6.0, w * CGFloat(level))
            let amp: CGFloat = 3.2
            let steps = 36

            // 后层水波（更通透柔和，减少色块割裂）
            var backPath = Path()
            backPath.move(to: CGPoint(x: 0, y: 0))
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps)
                let y = t * h
                // 上下边缘自然收敛，避免贴边产生生硬折角
                let envelope = sin(Double(t) * .pi)
                let ripple = sin(Double(t) * .pi * 2.0 + 0.9) * Double(amp * 0.85) * (0.45 + 0.55 * envelope)
                let x = min(w, max(0, fillWidth + 2.4 + CGFloat(ripple)))
                backPath.addLine(to: CGPoint(x: x, y: y))
            }
            backPath.addLine(to: CGPoint(x: 0, y: h))
            backPath.closeSubpath()

            context.fill(
                backPath,
                with: .linearGradient(
                    Gradient(colors: [
                        PosterTheme.accentViolet.opacity(0.28),
                        PosterTheme.accent.opacity(0.20)
                    ]),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: fillWidth + 5, y: h)
                )
            )

            // 前层水波
            var frontPath = Path()
            var crest: [CGPoint] = []
            frontPath.move(to: CGPoint(x: 0, y: 0))
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps)
                let y = t * h
                let envelope = sin(Double(t) * .pi)
                let primary = sin(Double(t) * .pi * 2.2 - 0.35) * Double(amp) * (0.4 + 0.6 * envelope)
                let secondary = cos(Double(t) * .pi * 4.0 + 0.4) * Double(amp * 0.25) * envelope
                let x = min(w, max(0, fillWidth + CGFloat(primary + secondary)))
                let pt = CGPoint(x: x, y: y)
                crest.append(pt)
                frontPath.addLine(to: pt)
            }
            frontPath.addLine(to: CGPoint(x: 0, y: h))
            frontPath.closeSubpath()

            context.fill(
                frontPath,
                with: .linearGradient(
                    Gradient(colors: [
                        PosterTheme.accentViolet.opacity(0.46),
                        PosterTheme.accent.opacity(0.72),
                        Color.white.opacity(0.22)
                    ]),
                    startPoint: CGPoint(x: 0, y: h * 0.5),
                    endPoint: CGPoint(x: fillWidth + amp, y: h * 0.5)
                )
            )

            // 纤细光学折射高光水线（两端自然羽化淡出，无生硬粗白边）
            if crest.count >= 2 && level < 0.99 {
                var crestPath = Path()
                crestPath.move(to: crest[0])
                for pt in crest.dropFirst() {
                    crestPath.addLine(to: pt)
                }
                context.stroke(
                    crestPath,
                    with: .linearGradient(
                        Gradient(colors: [
                            .white.opacity(0.06),
                            .white.opacity(0.76),
                            .white.opacity(0.76),
                            .white.opacity(0.08)
                        ]),
                        startPoint: CGPoint(x: fillWidth, y: 0),
                        endPoint: CGPoint(x: fillWidth, y: h)
                    ),
                    style: StrokeStyle(lineWidth: 0.95, lineCap: .round, lineJoin: .round)
                )
            }
        }
    }
}

// MARK: - 真实比例 macOS 顶部菜单栏组件（紧挨右侧系统图标左侧）

struct RealMacOSMenuBar: View {
    let showInlineCapsule: Bool
    let showMiniTrayIcon: Bool
    let capsuleMode: CapsuleRenderMode
    let highlightRingOnCapsule: Bool

    init(
        showInlineCapsule: Bool = true,
        showMiniTrayIcon: Bool = false,
        capsuleMode: CapsuleRenderMode = .lyrics(text: PosterTheme.gemLyricHero, progress: 0.64),
        highlightRingOnCapsule: Bool = false
    ) {
        self.showInlineCapsule = showInlineCapsule
        self.showMiniTrayIcon = showMiniTrayIcon
        self.capsuleMode = capsuleMode
        self.highlightRingOnCapsule = highlightRingOnCapsule
    }

    var body: some View {
        HStack(spacing: 0) {
            // 左侧系统菜单
            HStack(spacing: 16) {
                Image(systemName: "apple.logo")
                    .font(.system(size: 13.5, weight: .semibold))
                Text("访达")
                    .font(.system(size: 12.5, weight: .bold))
                ForEach(["文件", "编辑", "显示", "前往", "窗口", "帮助"], id: \.self) { item in
                    Text(item)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.86))
                }
            }
            .foregroundStyle(.white)
            .padding(.leading, 18)

            Spacer(minLength: 16)

            // 右侧系统状态栏区域：AuraBar 紧挨在系统图标的左侧（真实 NSStatusItem 排列逻辑）
            HStack(spacing: 12) {
                if showInlineCapsule {
                    RealAuraBarCapsule(
                        width: 286,
                        height: 22,
                        isFloating: false,
                        mode: capsuleMode,
                        scale: 1.0
                    )
                    .overlay(
                        Group {
                            if highlightRingOnCapsule {
                                Capsule(style: .continuous)
                                    .strokeBorder(PosterTheme.accent.opacity(0.75), lineWidth: 1.1)
                                    .padding(-2.5)
                                    .shadow(color: PosterTheme.accent.opacity(0.45), radius: 5)
                            }
                        }
                    )
                }

                if showMiniTrayIcon {
                    Image(systemName: "waveform.circle.fill")
                        .font(.system(size: 13.5))
                        .foregroundStyle(PosterTheme.accent)
                }

                Image(systemName: "battery.100percent")
                    .font(.system(size: 13.5))
                Image(systemName: "wifi")
                    .font(.system(size: 12.5))
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12))
                Image(systemName: "switch.2")
                    .font(.system(size: 12.5))
                Text("周一 04:15")
                    .font(.system(size: 12.5, weight: .medium))
                    .monospacedDigit()
            }
            .foregroundStyle(.white.opacity(0.92))
            .padding(.trailing, 18)
        }
        .frame(height: 28)
        .background(
            Color(red: 0.08, green: 0.10, blue: 0.16).opacity(0.82)
        )
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.white.opacity(0.10)).frame(height: 0.6)
        }
    }
}

/// 精致的 macOS 桌面视窗外壳
struct MacDesktopViewport<Content: View>: View {
    let showInlineCapsule: Bool
    let showMiniTrayIcon: Bool
    let capsuleMode: CapsuleRenderMode
    let highlightRingOnCapsule: Bool
    @ViewBuilder let desktopContent: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            RealMacOSMenuBar(
                showInlineCapsule: showInlineCapsule,
                showMiniTrayIcon: showMiniTrayIcon,
                capsuleMode: capsuleMode,
                highlightRingOnCapsule: highlightRingOnCapsule
            )

            ZStack {
                // 优雅的 macOS 暗黑极光壁纸
                LinearGradient(
                    colors: [
                        Color(red: 0.07, green: 0.11, blue: 0.22),
                        Color(red: 0.10, green: 0.15, blue: 0.30),
                        Color(red: 0.06, green: 0.08, blue: 0.15)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // 柔和丝绸壁纸光带
                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [PosterTheme.accent.opacity(0.26), PosterTheme.accentViolet.opacity(0.22), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 900, height: 240)
                    .rotationEffect(.degrees(-8))
                    .offset(x: 40, y: 10)
                    .blur(radius: 30)

                desktopContent()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.55), radius: 28, y: 14)
    }
}

// MARK: - 真实比例 ControlPanelView 静态复刻（100% 对齐 Sources/AuraBar/UI/ControlPanelView.swift）

struct RealControlPanelCard: View {
    var body: some View {
        VStack(spacing: 11) {
            // 顶部栏：Apple Music + 菜单栏/悬浮窗切换
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "music.note")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(PosterTheme.accent)
                    Text("Apple Music")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.92))
                }
                Spacer()
                HStack(spacing: 2) {
                    HStack(spacing: 3) {
                        Image(systemName: "menubar.rectangle").font(.system(size: 9.5))
                        Text("菜单栏").font(.system(size: 10.5, weight: .semibold))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(PosterTheme.accent.opacity(0.88)))
                    .foregroundStyle(.white)

                    HStack(spacing: 3) {
                        Image(systemName: "macwindow.on.rectangle").font(.system(size: 9.5))
                        Text("悬浮窗").font(.system(size: 10.5, weight: .medium))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .foregroundStyle(.white.opacity(0.68))
                }
                .padding(2)
                .background(Capsule().fill(Color.white.opacity(0.10)))
            }

            // 正在播放卡片
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    AlbumArtworkView(size: 54, cornerRadius: 11, style: .taylorFearless)
                        .shadow(color: PosterTheme.accentGold.opacity(0.32), radius: 8, y: 3)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(PosterTheme.taylorTitle)
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(PosterTheme.taylorArtist)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.75))
                            .lineLimit(1)
                        Text(PosterTheme.taylorAlbum)
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.48))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }

                // 进度条
                VStack(spacing: 4) {
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.16)).frame(height: 4)
                        Capsule().fill(PosterTheme.accent).frame(width: 145, height: 4)
                        Circle().fill(.white).frame(width: 9, height: 9).offset(x: 141)
                    }
                    HStack {
                        Text("1:42")
                        Spacer()
                        Text("3:58")
                    }
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.55))
                }

                // 播放控制
                HStack(spacing: 28) {
                    Image(systemName: "backward.fill").font(.system(size: 14)).foregroundStyle(.white.opacity(0.88))
                    Image(systemName: "pause.circle.fill").font(.system(size: 30)).foregroundStyle(.white)
                    Image(systemName: "forward.fill").font(.system(size: 14)).foregroundStyle(.white.opacity(0.88))
                }
            }
            .padding(11)
            .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color.white.opacity(0.08)))

            // 实时歌词预览卡片
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("实时歌词", systemImage: "quote.bubble")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.76))
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach(["-0.2s", "0.0s", "+0.2s"], id: \.self) { label in
                            Text(label)
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.82))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(Color.white.opacity(0.12)))
                        }
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.82))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(Color.white.opacity(0.12)))
                    }
                }

                VStack(alignment: .leading, spacing: 3.5) {
                    Text(PosterTheme.taylorLyricMain)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(
                            LinearGradient(colors: [.white, PosterTheme.accentGold], startPoint: .leading, endPoint: .trailing)
                        )
                        .lineLimit(1)
                    Text(PosterTheme.taylorLyricTrans)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.74))
                        .lineLimit(1)
                    Text(PosterTheme.taylorLyricNext)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.42))
                        .lineLimit(1)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.07)))

            // 音量 + 音频输出设备列表
            VStack(spacing: 7) {
                HStack(spacing: 8) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(width: 18)
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.16)).frame(height: 4.5)
                        Capsule().fill(PosterTheme.accent).frame(width: 162, height: 4.5)
                        Circle().fill(.white).frame(width: 11, height: 11).offset(x: 156)
                    }
                    Text("72%")
                        .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.78))
                        .frame(width: 32, alignment: .trailing)
                }

                Rectangle().fill(Color.white.opacity(0.10)).frame(height: 0.7)

                VStack(spacing: 4) {
                    DeviceRow(symbol: "airpodspro", name: "AirPods Pro", active: true)
                    DeviceRow(symbol: "laptopcomputer", name: "MacBook Pro 扬声器", active: false)
                    DeviceRow(symbol: "display", name: "Studio Display 扬声器", active: false)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.07)))

            // 底部快捷栏
            HStack(spacing: 14) {
                HStack(spacing: 2) {
                    Text("紧凑").font(.system(size: 9.5)).foregroundStyle(.white.opacity(0.58)).padding(.horizontal, 6).padding(.vertical, 3)
                    Text("标准").font(.system(size: 9.5, weight: .semibold)).foregroundStyle(.white).padding(.horizontal, 6).padding(.vertical, 3).background(Capsule().fill(Color.white.opacity(0.22)))
                    Text("宽屏歌词").font(.system(size: 9.5)).foregroundStyle(.white.opacity(0.58)).padding(.horizontal, 6).padding(.vertical, 3)
                }
                .padding(2)
                .background(Capsule().fill(Color.white.opacity(0.08)))

                HStack(spacing: 4) {
                    Image(systemName: "checkmark.square.fill").font(.system(size: 10.5)).foregroundStyle(PosterTheme.accent)
                    Text("胶囊歌词").font(.system(size: 10)).foregroundStyle(.white.opacity(0.76))
                }
                Spacer()
                Image(systemName: "power")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.68))
                    .padding(5)
                    .background(Circle().fill(Color.white.opacity(0.10)))
            }
        }
        .padding(13)
        .frame(width: 348)
        .background(
            ZStack {
                Color(red: 0.08, green: 0.11, blue: 0.18).opacity(0.92)
                LinearGradient(
                    colors: [PosterTheme.accent.opacity(0.15), Color.black.opacity(0.25)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.20), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.55), radius: 26, y: 12)
    }
}

struct DeviceRow: View {
    let symbol: String
    let name: String
    let active: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 10.5))
                .foregroundStyle(active ? PosterTheme.accent : .white.opacity(0.75))
                .frame(width: 15)
            Text(name)
                .font(.system(size: 11, weight: active ? .semibold : .regular))
                .foregroundStyle(.white.opacity(active ? 1.0 : 0.78))
            Spacer()
            if active {
                Image(systemName: "checkmark")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(PosterTheme.accent)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(active ? Color.white.opacity(0.13) : Color.clear)
        )
    }
}

struct FeatureBadgePill: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(PosterTheme.accent)
            Text(text)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.88))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Capsule().fill(Color.white.opacity(0.07)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.8))
    }
}

// MARK: - 海报 01：主视觉封面（真实菜单栏紧挨右侧状态图标 + 22pt 纤细比例特写）

struct Poster01Hero: View {
    var body: some View {
        PosterFrame(pageIndex: "01 / 04", pageLabel: "外观与实机比例", glowOffset: .zero) {
            VStack(spacing: 28) {
                // 标题区
                VStack(spacing: 10) {
                    Text("让菜单栏的留白，从此流淌旋律与歌词")
                        .font(.system(size: 42, weight: .bold))
                        .foregroundStyle(.white)
                        .tracking(-0.5)
                    Text("紧挨右侧系统图标原生排布 · 22pt 纤细液态玻璃胶囊 · 纯原生 Swift 构建仅 1.5MB")
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(.white.opacity(0.66))
                }
                .padding(.top, 4)

                // 真实比例 macOS 顶部桌面演示视窗（胶囊严格 22pt 高、紧挨右侧状态栏图标左侧）
                ZStack(alignment: .bottom) {
                    MacDesktopViewport(
                        showInlineCapsule: true,
                        showMiniTrayIcon: false,
                        capsuleMode: .lyrics(text: PosterTheme.gemLyricHero, progress: 0.64, artwork: .gemStarlight, accent: PosterTheme.accent),
                        highlightRingOnCapsule: true
                    ) {
                        ZStack {
                            // 从实机菜单栏右侧胶囊位置垂直连向特写卡片的细腻引导虚线
                            Canvas { ctx, size in
                                let startX = size.width - 332
                                var path = Path()
                                path.move(to: CGPoint(x: startX, y: 6))
                                path.addLine(to: CGPoint(x: startX, y: 58))
                                path.addLine(to: CGPoint(x: size.width * 0.5, y: 58))
                                path.addLine(to: CGPoint(x: size.width * 0.5, y: 86))
                                ctx.stroke(
                                    path,
                                    with: .color(PosterTheme.accent.opacity(0.42)),
                                    style: StrokeStyle(lineWidth: 1.1, dash: [4, 4])
                                )
                                ctx.fill(
                                    Path(ellipseIn: CGRect(x: startX - 3, y: 3, width: 6, height: 6)),
                                    with: .color(PosterTheme.accent.opacity(0.85))
                                )
                            }

                            VStack(spacing: 16) {
                                Spacer().frame(height: 80)

                                // 引导标注条
                                HStack(spacing: 6) {
                                    Circle().fill(PosterTheme.accent).frame(width: 6, height: 6)
                                    Text("实机菜单栏比例：紧挨系统状态栏左侧 · 22pt 纤细高度不抢视觉")
                                        .font(.system(size: 12.5, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.82))
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(Color.black.opacity(0.42)))
                                .overlay(Capsule().strokeBorder(PosterTheme.accent.opacity(0.35), lineWidth: 0.8))

                                // 局部 2.2x 细节放大镜卡片（严格保持 286:22 真实纤细长宽比）
                                VStack(spacing: 14) {
                                    HStack {
                                        Text("2.2× 细节特写")
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .foregroundStyle(PosterTheme.accent)
                                        Text("· 严格保持 286×22pt 真实长宽比")
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(.white.opacity(0.55))
                                        Spacer()
                                        Text("G.E.M. 邓紫棋 · 光年之外")
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(.white.opacity(0.62))
                                    }

                                    RealAuraBarCapsule(
                                        width: 286,
                                        height: 22,
                                        isFloating: true,
                                        mode: .lyrics(text: PosterTheme.gemLyricHero, progress: 0.64, artwork: .gemStarlight, accent: PosterTheme.accent),
                                        scale: 2.2
                                    )
                                }
                                .padding(.horizontal, 26)
                                .padding(.vertical, 24)
                                .frame(width: 690)
                                .background(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .fill(Color(red: 0.05, green: 0.07, blue: 0.13).opacity(0.80))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.15), lineWidth: 1)
                                )

                                Spacer()
                            }
                        }
                    }
                    .frame(width: 1160, height: 420)
                }

                // 底部统一特性标签
                HStack(spacing: 14) {
                    FeatureBadgePill(icon: "music.note", text: "Apple Music 深度适配")
                    FeatureBadgePill(icon: "text.bubble.fill", text: "逐字高亮与双语歌词")
                    FeatureBadgePill(icon: "cpu", text: "原生 Swift 仅 1.5MB")
                    FeatureBadgePill(icon: "lock.shield", text: "无需辅助功能权限")
                }
                .padding(.bottom, 34)
            }
        }
    }
}

// MARK: - 海报 02：菜单栏 × 桌面悬浮，两种形态随心切换（清晰直白、同场景对照）

struct Poster02DualMode: View {
    var body: some View {
        PosterFrame(pageIndex: "02 / 04", pageLabel: "菜单栏与桌面悬浮", glowOffset: CGSize(width: 80, height: -20)) {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Text("菜单栏停靠，或桌面自由悬浮")
                        .font(.system(size: 42, weight: .bold))
                        .foregroundStyle(.white)
                        .tracking(-0.5)
                    Text("同一颗纤细音乐胶囊，可在系统状态栏与自由悬浮窗之间一键切换，按住即可拖拽到任意位置")
                        .font(.system(size: 17))
                        .foregroundStyle(.white.opacity(0.66))
                }

                // 上下/左右两块同风格真实桌面场景对比
                HStack(spacing: 26) {
                    // 左卡：嵌入系统菜单栏
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("模式一 · 嵌入系统菜单栏", systemImage: "menubar.rectangle")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("NSStatusItem")
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundStyle(PosterTheme.accent)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(PosterTheme.accent.opacity(0.15)))
                        }

                        Text("紧挨右侧状态栏图标排列，零桌面遮挡；左侧菜单变长时由系统自动避让。")
                            .font(.system(size: 13.5))
                            .foregroundStyle(.white.opacity(0.68))
                            .lineSpacing(3)

                        // 真实菜单栏右半部特写视窗
                        VStack(spacing: 0) {
                            HStack(spacing: 10) {
                                Spacer()
                                RealAuraBarCapsule(
                                    width: 268,
                                    height: 22,
                                    isFloating: false,
                                    mode: .lyrics(text: PosterTheme.gemLyricMenu, progress: 0.62, artwork: .gemStarlight, accent: PosterTheme.accent)
                                )
                                    .overlay(
                                        Capsule().strokeBorder(PosterTheme.accent.opacity(0.85), lineWidth: 1.1).padding(-2.5)
                                    )
                                Image(systemName: "wifi").font(.system(size: 11.5))
                                Image(systemName: "switch.2").font(.system(size: 11.5))
                                Text("04:15").font(.system(size: 11.5, weight: .medium)).monospacedDigit()
                            }
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.horizontal, 14)
                            .frame(height: 28)
                            .background(Color(red: 0.08, green: 0.10, blue: 0.16).opacity(0.9))
                            .overlay(alignment: .bottom) {
                                Rectangle().fill(.white.opacity(0.1)).frame(height: 0.6)
                            }

                            ZStack {
                                LinearGradient(
                                    colors: [Color(red: 0.08, green: 0.13, blue: 0.25), Color(red: 0.05, green: 0.08, blue: 0.16)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                // 模拟清爽无遮挡的代码/文档窗口（带微弱内容骨架条增加画面层次）
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color.white.opacity(0.05))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.8)
                                    )
                                    .overlay(alignment: .topLeading) {
                                        VStack(alignment: .leading, spacing: 14) {
                                            HStack(spacing: 6) {
                                                Circle().fill(Color.red.opacity(0.7)).frame(width: 8, height: 8)
                                                Circle().fill(Color.yellow.opacity(0.7)).frame(width: 8, height: 8)
                                                Circle().fill(Color.green.opacity(0.7)).frame(width: 8, height: 8)
                                                Text("工作窗口完全不被遮挡")
                                                    .font(.system(size: 11))
                                                    .foregroundStyle(.white.opacity(0.48))
                                                    .padding(.leading, 8)
                                            }
                                            VStack(alignment: .leading, spacing: 10) {
                                                RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.07)).frame(width: 240, height: 8)
                                                RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.05)).frame(width: 360, height: 8)
                                                RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.06)).frame(width: 300, height: 8)
                                                RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.045)).frame(width: 410, height: 8)
                                                RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.05)).frame(width: 210, height: 8)
                                            }
                                            .padding(.top, 6)
                                        }
                                        .padding(14)
                                    }
                                    .padding(18)
                            }
                        }
                        .frame(height: 256)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.16), lineWidth: 1))
                    }
                    .padding(22)
                    .frame(width: 575)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white.opacity(0.045)))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 1))

                    // 右卡：自由悬浮模式
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("模式二 · 桌面自由悬浮", systemImage: "macwindow.on.rectangle")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("NSPanel")
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundStyle(PosterTheme.accentViolet)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(PosterTheme.accentViolet.opacity(0.18)))
                        }

                        Text("按住胶囊拖至屏幕角落或副屏，支持全屏置顶，状态栏保留极简小图标。")
                            .font(.system(size: 13.5))
                            .foregroundStyle(.white.opacity(0.68))
                            .lineSpacing(3)

                        // 真实桌面悬浮视窗
                        VStack(spacing: 0) {
                            HStack(spacing: 10) {
                                Spacer()
                                Image(systemName: "waveform.circle.fill")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(PosterTheme.accent)
                                    .padding(2.5)
                                    .background(Circle().strokeBorder(PosterTheme.accent.opacity(0.75), lineWidth: 1))
                                Image(systemName: "wifi").font(.system(size: 11.5))
                                Image(systemName: "switch.2").font(.system(size: 11.5))
                                Text("04:15").font(.system(size: 11.5, weight: .medium)).monospacedDigit()
                            }
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.horizontal, 14)
                            .frame(height: 28)
                            .background(Color(red: 0.08, green: 0.10, blue: 0.16).opacity(0.9))
                            .overlay(alignment: .bottom) {
                                Rectangle().fill(.white.opacity(0.1)).frame(height: 0.6)
                            }

                            ZStack {
                                LinearGradient(
                                    colors: [Color(red: 0.08, green: 0.13, blue: 0.25), Color(red: 0.05, green: 0.08, blue: 0.16)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )

                                // 模拟背景全屏内容窗口轮廓（弱对比画布 + 底部媒体进度条示意）
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color.white.opacity(0.04))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.8)
                                    )
                                    .overlay(alignment: .bottom) {
                                        HStack(spacing: 10) {
                                            RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.08)).frame(width: 24, height: 6)
                                            Capsule().fill(Color.white.opacity(0.07)).frame(height: 4)
                                            RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.08)).frame(width: 36, height: 6)
                                        }
                                        .padding(.horizontal, 18)
                                        .padding(.bottom, 14)
                                    }
                                    .padding(18)

                                // 自由悬浮在窗口上方的纤细胶囊（真实 26pt 高 + 柔和阴影）
                                VStack(spacing: 10) {
                                    RealAuraBarCapsule(
                                        width: 286,
                                        height: 26,
                                        isFloating: true,
                                        mode: .lyrics(text: PosterTheme.taylorLyricCapsule, progress: 0.68, artwork: .taylorFearless, accent: PosterTheme.accentGold),
                                        scale: 1.15
                                    )
                                        .overlay(
                                            Capsule().strokeBorder(PosterTheme.accentViolet.opacity(0.85), lineWidth: 1.1).padding(-2.5)
                                        )

                                    HStack(spacing: 5) {
                                        Image(systemName: "hand.draw.fill").font(.system(size: 10.5))
                                        Text("自由拖拽定位 · 支持全屏应用置顶显示")
                                            .font(.system(size: 11, weight: .medium))
                                    }
                                    .foregroundStyle(.white.opacity(0.76))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Color.black.opacity(0.42)))
                                }
                            }
                        }
                        .frame(height: 256)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.16), lineWidth: 1))
                    }
                    .padding(22)
                    .frame(width: 575)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white.opacity(0.045)))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 1))
                }

                // 底部统一操作提示条
                HStack(spacing: 14) {
                    Text("面板顶部或右键菜单随时切换：")
                        .font(.system(size: 13.5))
                        .foregroundStyle(.white.opacity(0.60))

                    HStack(spacing: 3) {
                        HStack(spacing: 5) {
                            Image(systemName: "menubar.rectangle").font(.system(size: 11))
                            Text("菜单栏").font(.system(size: 12, weight: .semibold))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(PosterTheme.accent))
                        .foregroundStyle(.white)

                        HStack(spacing: 5) {
                            Image(systemName: "macwindow.on.rectangle").font(.system(size: 11))
                            Text("悬浮窗").font(.system(size: 12, weight: .medium))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .foregroundStyle(.white.opacity(0.72))
                    }
                    .padding(3)
                    .background(Capsule().fill(Color.white.opacity(0.10)))
                    .overlay(Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 0.8))
                }
                .padding(.bottom, 34)
            }
        }
    }
}

// MARK: - 海报 03：悬停滚轮光学水波调音（保持真实纤细比例 + 多水位状态展示）

struct Poster03WaterWave: View {
    var body: some View {
        PosterFrame(pageIndex: "03 / 04", pageLabel: "光学水波调音", glowOffset: CGSize(width: -60, height: 30)) {
            VStack(spacing: 26) {
                VStack(spacing: 10) {
                    Text("悬停滚轮，指尖泛起光学水波")
                        .font(.system(size: 42, weight: .bold))
                        .foregroundStyle(.white)
                        .tracking(-0.5)
                    Text("鼠标移到胶囊上轻滑滚轮或触控板，通过原生 CoreAudio 丝滑调节系统音量，水波随封面主色动态流动")
                        .font(.system(size: 17))
                        .foregroundStyle(.white.opacity(0.66))
                }

                // 中央大特写展示卡片（严格保持 286×26pt 真实长宽比，绝不画胖）
                VStack(spacing: 24) {
                    HStack {
                        HStack(spacing: 8) {
                            Image(systemName: "computermouse.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(PosterTheme.accent)
                            Text("悬停 + 上下滚动")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.9))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(PosterTheme.accent.opacity(0.15)))

                        Spacer()

                        Text("2.6× 真实比例微距渲染 · 双层液体波峰与光学折射高光")
                            .font(.system(size: 12.5))
                            .foregroundStyle(.white.opacity(0.55))
                    }

                    // 2.6x 主特写胶囊（54% 液面精准落于左侧文字与右侧设备名之间的黄金视觉区）
                    RealAuraBarCapsule(
                        width: 286,
                        height: 26,
                        isFloating: true,
                        mode: .volume(level: 0.54, muted: false, deviceName: "AirPods Pro"),
                        scale: 2.6
                    )
                    .shadow(color: PosterTheme.accent.opacity(0.32), radius: 28, y: 8)
                    .padding(.vertical, 14)

                    // 三个真实水位状态横向对比，避开文字与图标碰撞区
                    HStack(spacing: 22) {
                        VolumeStateSample(label: "轻柔低音量 · 38%", level: 0.38, muted: false)
                        VolumeStateSample(label: "日常舒适音量 · 58%", level: 0.58, muted: false)
                        VolumeStateSample(label: "一键静音反馈", level: 0.0, muted: true)
                    }
                }
                .padding(.horizontal, 36)
                .padding(.vertical, 30)
                .frame(width: 1160)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color.white.opacity(0.045))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.13), lineWidth: 1)
                )

                HStack(spacing: 14) {
                    FeatureBadgePill(icon: "waveform.path", text: "阻尼惯性水波物理")
                    FeatureBadgePill(icon: "speaker.wave.3.fill", text: "CoreAudio 直调系统音量")
                    FeatureBadgePill(icon: "keyboard", text: "同步响应键盘音量键")
                    FeatureBadgePill(icon: "paintpalette.fill", text: "提取专辑封面主色调")
                }
                .padding(.bottom, 34)
            }
        }
    }
}

struct VolumeStateSample: View {
    let label: String
    let level: Double
    let muted: Bool

    var body: some View {
        VStack(spacing: 10) {
            RealAuraBarCapsule(
                width: 286,
                height: 24,
                isFloating: true,
                mode: .volume(level: level, muted: muted, deviceName: "AirPods Pro"),
                scale: 1.05
            )
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.58))
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 18)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.black.opacity(0.24))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.8)
        )
    }
}

// MARK: - 海报 04：全能液态控制面板（左文案 + 右实机 100% 完整无裁切控制面板）

struct Poster04ControlPanel: View {
    var body: some View {
        PosterFrame(pageIndex: "04 / 04", pageLabel: "全能控制面板", glowOffset: CGSize(width: 120, height: 20)) {
            HStack(spacing: 56) {
                // 左侧核心功能说明
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("轻点胶囊，一触展开")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(PosterTheme.accent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(PosterTheme.accent.opacity(0.15)))

                        Text("播控、双语歌词\n与音频设备切换")
                            .font(.system(size: 42, weight: .bold))
                            .foregroundStyle(.white)
                            .lineSpacing(6)
                            .tracking(-0.5)

                        Text("将高频音乐操作收拢于一方通透液态卡片，\n点击即用、用完即走，不打断专注工作流。")
                            .font(.system(size: 16))
                            .foregroundStyle(.white.opacity(0.65))
                            .lineSpacing(4)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        PanelFeatureRow(
                            icon: "music.note.list",
                            title: "Apple Music 毫秒级实时同步",
                            desc: "监听系统分布式通知瞬间响应切歌与播控，未打开 Music 时绝不意外唤醒。"
                        )
                        PanelFeatureRow(
                            icon: "captions.bubble.fill",
                            title: "逐字双语歌词 & ±0.2s 独立微调",
                            desc: "接入 LRCLIB 自动本地缓存，支持双语译文与单曲时间轴偏移持久化记忆。"
                        )
                        PanelFeatureRow(
                            icon: "airpodspro",
                            title: "CoreAudio 输出设备一键切换",
                            desc: "实时识别扬声器、AirPods、蓝牙耳机与外接显示器，点击即可切换默认输出。"
                        )
                        PanelFeatureRow(
                            icon: "puzzlepiece.extension.fill",
                            title: "可扩展多媒体源架构",
                            desc: "首发深度适配 Apple Music，后续陆续扩展 Spotify、网易云音乐与 QQ 音乐。"
                        )
                    }
                }
                .frame(width: 530, alignment: .leading)

                // 右侧：真实顶部菜单栏胶囊 + 下方完整无裁切控制面板
                VStack(alignment: .trailing, spacing: 10) {
                    // 迷你真实菜单栏条（与前 3 张图完全对齐）
                    HStack(spacing: 10) {
                        RealAuraBarCapsule(
                            width: 266,
                            height: 22,
                            isFloating: false,
                            mode: .lyrics(text: PosterTheme.taylorLyricMain, progress: 0.66, artwork: .taylorFearless, accent: PosterTheme.accentGold)
                        )
                            .overlay(Capsule().strokeBorder(PosterTheme.accent.opacity(0.9), lineWidth: 1.2).padding(-2.5))
                        Image(systemName: "wifi").font(.system(size: 11.5))
                        Image(systemName: "switch.2").font(.system(size: 11.5))
                        Text("04:15").font(.system(size: 11.5, weight: .medium)).monospacedDigit()
                    }
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 14)
                    .frame(height: 30)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color(red: 0.08, green: 0.10, blue: 0.16).opacity(0.92))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(.white.opacity(0.14), lineWidth: 0.8)
                    )

                    RealControlPanelCard()
                        .scaleEffect(1.06, anchor: .topTrailing)
                        .frame(width: 348 * 1.06, height: 540, alignment: .topTrailing)
                }
                .frame(width: 460, alignment: .trailing)
            }
            .padding(.horizontal, 74)
            .padding(.bottom, 26)
        }
    }
}

struct PanelFeatureRow: View {
    let icon: String
    let title: String
    let desc: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(PosterTheme.accent.opacity(0.14))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(PosterTheme.accent)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white.opacity(0.95))
                Text(desc)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.60))
                    .lineSpacing(2.5)
            }
        }
    }
}

// MARK: - 手机竖屏朋友圈合并版（9:16，720×1280 @2x => 1440×2560 无损 PNG）

struct MobilePosterFrame<Content: View>: View {
    static var size: CGSize { CGSize(width: 720, height: 1280) }

    let pageIndex: String
    let pageLabel: String
    let glowOffset: CGSize
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            // 严格锁定的 720×1280 暗黑极光背景，与横版系列视觉 100% 统一
            ZStack {
                LinearGradient(
                    colors: [PosterTheme.bgDeep, PosterTheme.bgMid, PosterTheme.bgDeep],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [PosterTheme.accent.opacity(0.25), Color.clear],
                            center: .center,
                            startRadius: 20,
                            endRadius: 380
                        )
                    )
                    .frame(width: 760, height: 760)
                    .offset(x: -160 + glowOffset.width, y: -340 + glowOffset.height)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [PosterTheme.accentViolet.opacity(0.22), Color.clear],
                            center: .center,
                            startRadius: 20,
                            endRadius: 360
                        )
                    )
                    .frame(width: 720, height: 720)
                    .offset(x: 200 + glowOffset.width * 0.5, y: 260 + glowOffset.height * 0.5)

                Canvas { ctx, size in
                    let step: CGFloat = 28
                    var path = Path()
                    for x in stride(from: step, to: size.width, by: step) {
                        for y in stride(from: step, to: size.height, by: step) {
                            path.addEllipse(in: CGRect(x: x, y: y, width: 1.15, height: 1.15))
                        }
                    }
                    ctx.fill(path, with: .color(.white.opacity(0.045)))
                }
            }
            .frame(width: Self.size.width, height: Self.size.height)
            .clipped()

            VStack(spacing: 0) {
                // 顶部品牌页眉
                HStack {
                    HStack(spacing: 9) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [PosterTheme.accent, PosterTheme.accentViolet],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 26, height: 26)
                            Image(systemName: "waveform")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        Text("AuraBar")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("·")
                            .foregroundStyle(.white.opacity(0.35))
                        Text("macOS 原生音乐胶囊")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.62))
                    }

                    Spacer()

                    HStack(spacing: 7) {
                        Text(pageLabel)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.62))
                        Text(pageIndex)
                            .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(PosterTheme.accent)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(PosterTheme.accent.opacity(0.14)))
                            .overlay(Capsule().strokeBorder(PosterTheme.accent.opacity(0.35), lineWidth: 0.8))
                    }
                }
                .padding(.horizontal, 38)
                .padding(.top, 34)
                .padding(.bottom, 18)

                content()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(width: Self.size.width, height: Self.size.height)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
    }
}

/// 朋友圈竖屏 01 / 02：外观与实机比例（邓紫棋中文）+ 菜单栏 × 桌面悬浮（中英同框）
struct MobilePoster01AppearanceAndModes: View {
    var body: some View {
        MobilePosterFrame(pageIndex: "01 / 02", pageLabel: "外观与双形态", glowOffset: .zero) {
            VStack(spacing: 28) {
                // 主标题区
                VStack(spacing: 10) {
                    Text("让菜单栏的留白，\n从此流淌旋律与歌词")
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .tracking(-0.4)
                    Text("原生 Swift 打造仅 1.5MB · Apple Music 实时逐字歌词")
                        .font(.system(size: 15.5))
                        .foregroundStyle(.white.opacity(0.66))
                }
                .padding(.top, 6)

                // 上半核心卡片：实机菜单栏紧挨右侧状态栏 + 2.0x 纤细比例特写（邓紫棋《光年之外》）
                VStack(spacing: 0) {
                    // 真实 macOS 菜单栏右侧视窗
                    HStack(spacing: 10) {
                        HStack(spacing: 10) {
                            Image(systemName: "apple.logo").font(.system(size: 12.5, weight: .semibold))
                            Text("访达").font(.system(size: 11.5, weight: .bold))
                            Text("文件").font(.system(size: 11.5)).foregroundStyle(.white.opacity(0.75))
                        }
                        Spacer(minLength: 8)
                        RealAuraBarCapsule(
                            width: 268,
                            height: 22,
                            isFloating: false,
                            mode: .lyrics(text: PosterTheme.gemLyricHero, progress: 0.64, artwork: .gemStarlight, accent: PosterTheme.accent)
                        )
                        .overlay(
                            Capsule().strokeBorder(PosterTheme.accent.opacity(0.78), lineWidth: 1.1).padding(-2.5)
                        )
                        Image(systemName: "wifi").font(.system(size: 11.5))
                        Image(systemName: "switch.2").font(.system(size: 11.5))
                        Text("04:15").font(.system(size: 11.5, weight: .medium)).monospacedDigit()
                    }
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.horizontal, 14)
                    .frame(height: 30)
                    .background(Color(red: 0.08, green: 0.10, blue: 0.16).opacity(0.92))
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(.white.opacity(0.10)).frame(height: 0.6)
                    }

                    // 桌面壁纸区 + 引导虚线 + 2.0x 同比例纤细特写
                    ZStack {
                        LinearGradient(
                            colors: [
                                Color(red: 0.07, green: 0.12, blue: 0.24),
                                Color(red: 0.05, green: 0.08, blue: 0.16)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )

                        // L 型引导虚线指向实机胶囊
                        Canvas { ctx, size in
                            let startX = size.width - 236
                            var path = Path()
                            path.move(to: CGPoint(x: startX, y: 6))
                            path.addLine(to: CGPoint(x: startX, y: 44))
                            path.addLine(to: CGPoint(x: size.width * 0.5, y: 44))
                            path.addLine(to: CGPoint(x: size.width * 0.5, y: 68))
                            ctx.stroke(
                                path,
                                with: .color(PosterTheme.accent.opacity(0.45)),
                                style: StrokeStyle(lineWidth: 1.1, dash: [4, 4])
                            )
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: startX - 3, y: 3, width: 6, height: 6)),
                                with: .color(PosterTheme.accent.opacity(0.9))
                            )
                        }

                        VStack(spacing: 14) {
                            Spacer().frame(height: 60)

                            HStack(spacing: 6) {
                                Circle().fill(PosterTheme.accent).frame(width: 6, height: 6)
                                Text("实机紧挨状态栏左侧 · 22pt 纤细高度不抢视觉")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.84))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color.black.opacity(0.42)))
                            .overlay(Capsule().strokeBorder(PosterTheme.accent.opacity(0.35), lineWidth: 0.8))

                            // 2.0x 细节放大卡片
                            VStack(spacing: 14) {
                                HStack {
                                    Text("2.0× 同比例特写")
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundStyle(PosterTheme.accent)
                                    Spacer()
                                    Text("G.E.M. 邓紫棋 · 光年之外")
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.68))
                                }

                                RealAuraBarCapsule(
                                    width: 286,
                                    height: 22,
                                    isFloating: true,
                                    mode: .lyrics(text: PosterTheme.gemLyricHero, progress: 0.64, artwork: .gemStarlight, accent: PosterTheme.accent),
                                    scale: 1.98
                                )
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 20)
                            .frame(width: 604)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color(red: 0.05, green: 0.07, blue: 0.13).opacity(0.82))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(.white.opacity(0.14), lineWidth: 0.9)
                            )

                            Spacer().frame(height: 24)
                        }
                    }
                    .frame(height: 286)
                }
                .frame(width: 644)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.16), lineWidth: 1))
                .shadow(color: .black.opacity(0.45), radius: 22, y: 10)

                // 下半核心区：菜单栏 × 桌面悬浮（中英双语同框对比）
                VStack(spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("菜单栏停靠，或桌面自由悬浮")
                                .font(.system(size: 21, weight: .bold))
                                .foregroundStyle(.white)
                            Text("一键无缝切换两种形态，中英文歌词实时跟手")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.60))
                        }
                        Spacer()
                        // 真实模式切换控件
                        HStack(spacing: 2) {
                            HStack(spacing: 4) {
                                Image(systemName: "menubar.rectangle").font(.system(size: 10))
                                Text("菜单栏").font(.system(size: 11, weight: .semibold))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(PosterTheme.accent))
                            .foregroundStyle(.white)

                            HStack(spacing: 4) {
                                Image(systemName: "macwindow.on.rectangle").font(.system(size: 10))
                                Text("悬浮窗").font(.system(size: 11, weight: .medium))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .foregroundStyle(.white.opacity(0.72))
                        }
                        .padding(2.5)
                        .background(Capsule().fill(Color.white.opacity(0.10)))
                        .overlay(Capsule().strokeBorder(.white.opacity(0.15), lineWidth: 0.8))
                    }

                    // 模式一卡片（中文歌词）
                    VStack(alignment: .leading, spacing: 11) {
                        HStack {
                            Label("模式一 · 嵌入系统菜单栏", systemImage: "menubar.rectangle")
                                .font(.system(size: 14.5, weight: .bold))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("零遮挡 · 系统自动避让")
                                .font(.system(size: 11.5))
                                .foregroundStyle(PosterTheme.accent)
                        }

                        VStack(spacing: 0) {
                            HStack(spacing: 10) {
                                Spacer()
                                RealAuraBarCapsule(
                                    width: 274,
                                    height: 22,
                                    isFloating: false,
                                    mode: .lyrics(text: PosterTheme.gemLyricMenu, progress: 0.62, artwork: .gemStarlight, accent: PosterTheme.accent)
                                )
                                .overlay(Capsule().strokeBorder(PosterTheme.accent.opacity(0.8), lineWidth: 1.0).padding(-2))
                                Image(systemName: "wifi").font(.system(size: 11))
                                Image(systemName: "switch.2").font(.system(size: 11))
                                Text("04:15").font(.system(size: 11, weight: .medium)).monospacedDigit()
                            }
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.horizontal, 12)
                            .frame(height: 28)
                            .background(Color(red: 0.08, green: 0.10, blue: 0.16).opacity(0.92))

                            // 更丰满的模拟无遮挡工作窗口
                            VStack(alignment: .leading, spacing: 11) {
                                HStack(spacing: 10) {
                                    HStack(spacing: 5) {
                                        Circle().fill(Color.red.opacity(0.7)).frame(width: 7, height: 7)
                                        Circle().fill(Color.yellow.opacity(0.7)).frame(width: 7, height: 7)
                                        Circle().fill(Color.green.opacity(0.7)).frame(width: 7, height: 7)
                                    }
                                    Text("工作窗口完整展示，零桌面遮挡")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(.white.opacity(0.48))
                                    Spacer()
                                }
                                VStack(alignment: .leading, spacing: 8) {
                                    RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.08)).frame(width: 250, height: 7)
                                    RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.055)).frame(width: 440, height: 7)
                                    RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.065)).frame(width: 340, height: 7)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .frame(height: 88)
                            .background(Color(red: 0.06, green: 0.10, blue: 0.19))
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(.white.opacity(0.14), lineWidth: 0.8))
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.045)))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 0.9))

                    // 模式二卡片（Taylor Swift 英文歌词 + 暖金自适应主题）
                    VStack(alignment: .leading, spacing: 11) {
                        HStack {
                            Label("模式二 · 桌面自由悬浮", systemImage: "macwindow.on.rectangle")
                                .font(.system(size: 14.5, weight: .bold))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("自由拖拽 · 全屏应用置顶")
                                .font(.system(size: 11.5))
                                .foregroundStyle(PosterTheme.accentGold)
                        }

                        ZStack {
                            LinearGradient(
                                colors: [Color(red: 0.08, green: 0.12, blue: 0.23), Color(red: 0.05, green: 0.08, blue: 0.16)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )

                            // 背景弱对比全屏内容窗口轮廓
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.white.opacity(0.03))
                                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.white.opacity(0.07), lineWidth: 0.7))
                                .padding(.horizontal, 14)
                                .padding(.top, 30)
                                .padding(.bottom, 12)

                            // 右上角微缩状态栏保留小图标示意
                            VStack {
                                HStack(spacing: 8) {
                                    Spacer()
                                    Image(systemName: "waveform.circle.fill")
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(PosterTheme.accent)
                                        .padding(2)
                                        .background(Circle().strokeBorder(PosterTheme.accent.opacity(0.7), lineWidth: 0.9))
                                    Image(systemName: "wifi").font(.system(size: 10.5))
                                    Text("04:15").font(.system(size: 10.5, weight: .medium)).monospacedDigit()
                                }
                                .foregroundStyle(.white.opacity(0.78))
                                .padding(.horizontal, 12)
                                .padding(.top, 7)
                                Spacer()
                            }

                            VStack(spacing: 12) {
                                RealAuraBarCapsule(
                                    width: 286,
                                    height: 26,
                                    isFloating: true,
                                    mode: .lyrics(text: PosterTheme.taylorLyricCapsule, progress: 0.68, artwork: .taylorFearless, accent: PosterTheme.accentGold),
                                    scale: 1.42
                                )
                                .overlay(
                                    Capsule().strokeBorder(PosterTheme.accentGold.opacity(0.75), lineWidth: 1.0).padding(-2.5)
                                )

                                HStack(spacing: 6) {
                                    Image(systemName: "hand.draw.fill").font(.system(size: 10.5))
                                    Text("Taylor Swift · Love Story  |  按住拖拽至屏幕任意位置")
                                        .font(.system(size: 11.5, weight: .medium))
                                }
                                .foregroundStyle(.white.opacity(0.76))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color.black.opacity(0.36)))
                            }
                            .padding(.top, 20)
                        }
                        .frame(height: 156)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(.white.opacity(0.14), lineWidth: 0.8))
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.045)))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 0.9))
                }
                .frame(width: 644)

                Spacer(minLength: 4)

                // 底部统一徽章
                HStack(spacing: 10) {
                    FeatureBadgePill(icon: "music.note", text: "Apple Music 首发")
                    FeatureBadgePill(icon: "text.bubble.fill", text: "中英逐字歌词")
                    FeatureBadgePill(icon: "cpu", text: "原生仅 1.5MB")
                }
                .padding(.bottom, 34)
            }
        }
    }
}

/// 朋友圈竖屏 02 / 02：光学水波调音 + 轻点展开全能液态控制面板（Taylor Swift 双语歌词与音频设备切换）
struct MobilePoster02WaterwaveAndPanel: View {
    var body: some View {
        MobilePosterFrame(pageIndex: "02 / 02", pageLabel: "水波调音与全能面板", glowOffset: CGSize(width: 40, height: 60)) {
            VStack(spacing: 20) {
                // 主标题区
                VStack(spacing: 10) {
                    Text("滚轮泛起光学水波，\n轻点掌控双语与声场")
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .tracking(-0.4)
                    Text("CoreAudio 零权限直调系统音量与设备 · 双语歌词 ±0.2s 微调")
                        .font(.system(size: 15.5))
                        .foregroundStyle(.white.opacity(0.66))
                }
                .padding(.top, 4)

                // 上半核心卡片：悬停滚轮光学水波调音特写
                VStack(spacing: 16) {
                    HStack {
                        HStack(spacing: 7) {
                            Image(systemName: "computermouse.fill")
                                .font(.system(size: 12.5))
                                .foregroundStyle(PosterTheme.accent)
                            Text("悬停滚轮调音量 · 光学水波物理")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        Text("CoreAudio 原生")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(PosterTheme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(PosterTheme.accent.opacity(0.14)))
                    }

                    // 2.05x 严格真实比例水波主特写（54% 黄金水位，零遮挡）
                    RealAuraBarCapsule(
                        width: 286,
                        height: 26,
                        isFloating: true,
                        mode: .volume(level: 0.54, muted: false, deviceName: "AirPods Pro"),
                        scale: 2.05
                    )
                    .shadow(color: PosterTheme.accent.opacity(0.32), radius: 22, y: 6)
                    .padding(.vertical, 6)

                    // 两个状态对比小条（38% & 静音）
                    HStack(spacing: 14) {
                        VStack(spacing: 7) {
                            RealAuraBarCapsule(
                                width: 286,
                                height: 24,
                                isFloating: true,
                                mode: .volume(level: 0.38, muted: false, deviceName: "AirPods Pro"),
                                scale: 0.94
                            )
                            Text("轻柔低音量 · 38%")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.white.opacity(0.58))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.black.opacity(0.24)))

                        VStack(spacing: 7) {
                            RealAuraBarCapsule(
                                width: 286,
                                height: 24,
                                isFloating: true,
                                mode: .volume(level: 0.0, muted: true, deviceName: "AirPods Pro"),
                                scale: 0.94
                            )
                            Text("一键静音反馈")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.white.opacity(0.58))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.black.opacity(0.24)))
                    }
                }
                .padding(20)
                .frame(width: 644)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white.opacity(0.045)))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.13), lineWidth: 1))

                // 下半核心区：轻点胶囊展开完整液态控制面板（Taylor Swift 双语歌词 + 设备列表）
                VStack(spacing: 12) {
                    // 迷你菜单栏状态条（与下方控制面板自然衔接）
                    HStack(spacing: 10) {
                        Text("轻点胶囊展开")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(PosterTheme.accentGold)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(PosterTheme.accentGold.opacity(0.15)))
                        Spacer()
                        RealAuraBarCapsule(
                            width: 266,
                            height: 22,
                            isFloating: false,
                            mode: .lyrics(text: PosterTheme.taylorLyricMain, progress: 0.66, artwork: .taylorFearless, accent: PosterTheme.accentGold)
                        )
                        .overlay(Capsule().strokeBorder(PosterTheme.accentGold.opacity(0.75), lineWidth: 1.0).padding(-2))
                        Image(systemName: "wifi").font(.system(size: 11))
                        Text("04:15").font(.system(size: 11, weight: .medium)).monospacedDigit()
                    }
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 14)
                    .frame(width: 644, height: 34)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(red: 0.08, green: 0.10, blue: 0.16).opacity(0.92)))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.white.opacity(0.14), lineWidth: 0.8))

                    // 控制面板主体 + 左侧分组标题与完整多行卖点卡，左右顶底齐平零截断
                    HStack(alignment: .center, spacing: 18) {
                        // 左侧卖点列（完整多行折行，彻底消除 ... 截断并填满垂直节奏）
                        VStack(alignment: .leading, spacing: 14) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("全能液态播控面板")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white)
                                Text("点击即用、用完即走，一切高频操作尽在一方卡片。")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(.white.opacity(0.58))
                                    .lineSpacing(3)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(.bottom, 4)

                            CompactMobileBullet(
                                icon: "captions.bubble.fill",
                                tint: PosterTheme.accentGold,
                                title: "中英双语逐字同步",
                                desc: "LRCLIB 自动本地缓存，支持单曲 ±0.2s 时间轴独立微调。"
                            )
                            CompactMobileBullet(
                                icon: "airpodspro",
                                tint: PosterTheme.accent,
                                title: "音频输出一键切换",
                                desc: "AirPods、内置扬声器与外接显示器即点即切，无需进系统设置。"
                            )
                            CompactMobileBullet(
                                icon: "puzzlepiece.extension.fill",
                                tint: PosterTheme.accentViolet,
                                title: "可扩展多播放器",
                                desc: "首发深度适配 Apple Music，后续陆续支持 Spotify、网易云与 QQ 音乐。"
                            )
                        }
                        .frame(width: 262, alignment: .leading)

                        // 右侧完整实机比例控制面板（1.04x 放大清晰无裁切）
                        RealControlPanelCard()
                            .scaleEffect(1.04, anchor: .center)
                            .frame(width: 348 * 1.04, height: 516, alignment: .center)
                    }
                    .frame(width: 644)
                }

                Spacer(minLength: 2)

                // 底部统一徽章
                HStack(spacing: 10) {
                    FeatureBadgePill(icon: "waveform.path", text: "光学水波调音")
                    FeatureBadgePill(icon: "airpodspro", text: "CoreAudio 切设备")
                    FeatureBadgePill(icon: "lock.shield", text: "本地运行零隐私采集")
                }
                .padding(.bottom, 34)
            }
        }
    }
}

struct CompactMobileBullet: View {
    let icon: String
    let tint: Color
    let title: String
    let desc: String

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(tint.opacity(0.16))
                        .frame(width: 28, height: 28)
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(tint)
                }
                Text(title)
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundStyle(.white.opacity(0.95))
            }
            Text(desc)
                .font(.system(size: 12.5))
                .foregroundStyle(.white.opacity(0.66))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.045)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.10), lineWidth: 0.8))
    }
}

// MARK: - Windows 11 底部任务栏专属版（48px 高度 · 左侧常驻 36pt 双行胶囊 · 2880×1620 无损 PNG）

enum Win11CapsuleMode {
    case dualLineLyrics(
        primary: String,
        secondary: String,
        progress: Double,
        artwork: DemoArtworkStyle,
        accent: Color
    )
    case waterWaveVolume(level: Double, deviceName: String)
}

/// 专为 Windows 11 48px 底部任务栏定制的 36pt 舒展型液态胶囊（原生支持双行歌词/双语显示）
struct Win11AuraBarCapsule: View {
    let width: CGFloat
    let height: CGFloat
    let mode: Win11CapsuleMode
    let scale: CGFloat

    init(
        width: CGFloat = 296,
        height: CGFloat = 36,
        mode: Win11CapsuleMode,
        scale: CGFloat = 1.0
    ) {
        self.width = width
        self.height = height
        self.mode = mode
        self.scale = scale
    }

    var body: some View {
        ZStack {
            // Win11 Fluent Acrylic 暗黑液态玻璃底色
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.14, green: 0.18, blue: 0.27).opacity(0.86),
                            Color(red: 0.09, green: 0.12, blue: 0.19).opacity(0.92)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            switch mode {
            case let .dualLineLyrics(_, _, _, _, accent):
                RadialGradient(
                    colors: [accent.opacity(0.24), Color.clear],
                    center: UnitPoint(x: 0.34, y: 0.5),
                    startRadius: 2,
                    endRadius: width * 0.48
                )
            case let .waterWaveVolume(level, _):
                OpticalWaterWaveFill(level: level)
            }

            switch mode {
            case let .dualLineLyrics(primary, secondary, progress, artwork, accent):
                HStack(spacing: 9) {
                    AlbumArtworkView(size: 26, cornerRadius: 6, style: artwork)

                    VStack(alignment: .leading, spacing: 1.5) {
                        // 主行：逐字扫光歌词
                        ZStack(alignment: .leading) {
                            Text(primary)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.42))
                                .lineLimit(1)
                            Text(primary)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.white, .white, accent],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .lineLimit(1)
                                .mask(alignment: .leading) {
                                    GeometryReader { geo in
                                        Rectangle().frame(width: geo.size.width * progress)
                                    }
                                }
                        }

                        // 副行：充分利用 Win11 48px 高度展示双语译文或歌名歌手
                        Text(secondary)
                            .font(.system(size: 9.5, weight: .regular))
                            .foregroundStyle(.white.opacity(0.62))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // 右侧三柱动态声波
                    HStack(alignment: .bottom, spacing: 2.2) {
                        Capsule().fill(accent).frame(width: 2.4, height: 7)
                        Capsule().fill(accent).frame(width: 2.4, height: 13)
                        Capsule().fill(accent).frame(width: 2.4, height: 5.5)
                    }
                    .frame(width: 13, height: 14)
                }
                .padding(.horizontal, 8)

            case let .waterWaveVolume(level, deviceName):
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.white.opacity(0.14))
                            .frame(width: 24, height: 24)
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text("音量 \(Int(round(level * 100)))%")
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text("滚轮实时调节")
                            .font(.system(size: 8.8, weight: .medium))
                            .foregroundStyle(.white.opacity(0.72))
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 4) {
                        Image(systemName: "airpodspro")
                            .font(.system(size: 10.5))
                        Text(deviceName)
                            .font(.system(size: 10.5, weight: .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(.white.opacity(0.88))
                }
                .padding(.horizontal, 9)
                .shadow(color: .black.opacity(0.32), radius: 1.5, y: 0.5)
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.30), .white.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.9
                )
        )
        .scaleEffect(scale)
        .frame(width: width * scale, height: height * scale)
    }
}

/// 精致的 Windows 11 任务栏居中图标单元
struct Win11TaskbarAppIcon<Content: View>: View {
    var isRunning: Bool = false
    var isActive: Bool = false
    @ViewBuilder let icon: () -> Content

    var body: some View {
        ZStack {
            if isActive {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Color.white.opacity(0.09))
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.6)
                    )
                    .frame(width: 38, height: 38)
            }

            icon()

            if isActive || isRunning {
                Capsule()
                    .fill(isActive ? PosterTheme.accent : Color.white.opacity(0.55))
                    .frame(width: isActive ? 15 : 6, height: 3)
                    .offset(y: 17)
            }
        }
        .frame(width: 40, height: 40)
    }
}

/// 真实比例 Windows 11 48px 底部任务栏（左侧 AuraBar 胶囊 · 中间居中软件图标 · 右侧系统托盘与双行时钟）
struct RealWin11Taskbar: View {
    var body: some View {
        ZStack {
            // Windows 11 暗黑 Mica/Acrylic 48px 任务栏背景
            Color(red: 0.09, green: 0.11, blue: 0.16).opacity(0.88)

            // 正中央：Windows 11 经典居中软件图标列
            HStack(spacing: 4) {
                // 1. Windows 11 开始按钮（四格天蓝方块）
                Win11TaskbarAppIcon {
                    VStack(spacing: 2) {
                        HStack(spacing: 2) {
                            RoundedRectangle(cornerRadius: 1.5).fill(Color(red: 0.34, green: 0.78, blue: 1.0)).frame(width: 9.5, height: 9.5)
                            RoundedRectangle(cornerRadius: 1.5).fill(Color(red: 0.24, green: 0.68, blue: 0.98)).frame(width: 9.5, height: 9.5)
                        }
                        HStack(spacing: 2) {
                            RoundedRectangle(cornerRadius: 1.5).fill(Color(red: 0.18, green: 0.60, blue: 0.95)).frame(width: 9.5, height: 9.5)
                            RoundedRectangle(cornerRadius: 1.5).fill(Color(red: 0.12, green: 0.50, blue: 0.90)).frame(width: 9.5, height: 9.5)
                        }
                    }
                }

                // 2. 搜索
                Win11TaskbarAppIcon {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white.opacity(0.9))
                }

                // 3. 文件资源管理器（经典 Win11 琥珀黄文件夹）
                Win11TaskbarAppIcon(isRunning: true) {
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 0.99, green: 0.82, blue: 0.34), Color(red: 0.92, green: 0.66, blue: 0.16)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 22, height: 17)
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(Color(red: 0.20, green: 0.55, blue: 0.90))
                            .frame(width: 10, height: 4)
                    }
                }

                // 4. Edge 风格浏览器
                Win11TaskbarAppIcon(isRunning: true) {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.20, green: 0.85, blue: 0.66), Color(red: 0.12, green: 0.54, blue: 0.92)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 22, height: 22)
                        .overlay(
                            Image(systemName: "globe")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.9))
                        )
                }

                // 5. Apple Music（运行中）
                Win11TaskbarAppIcon(isRunning: true) {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.99, green: 0.36, blue: 0.44), Color(red: 0.94, green: 0.16, blue: 0.32)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 22, height: 22)
                        .overlay(
                            Image(systemName: "music.note")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                        )
                }

                // 6. 代码编辑器（当前激活窗口）
                Win11TaskbarAppIcon(isRunning: true, isActive: true) {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.18, green: 0.64, blue: 0.98), Color(red: 0.08, green: 0.42, blue: 0.84)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 22, height: 22)
                        .overlay(
                            Image(systemName: "chevron.left.forwardslash.chevron.right")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                        )
                }

                // 7. Windows 终端
                Win11TaskbarAppIcon {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(Color(red: 0.22, green: 0.25, blue: 0.31))
                        .frame(width: 22, height: 19)
                        .overlay(
                            Text(">_")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.92))
                        )
                }
            }

            // 左右两侧：左侧空闲区常驻 AuraBar 胶囊，右侧标准 Win11 系统托盘
            HStack {
                // 左侧：AuraBar 36pt 舒展液态胶囊（完美利用 48px 高度）
                Win11AuraBarCapsule(
                    width: 296,
                    height: 36,
                    mode: .dualLineLyrics(
                        primary: PosterTheme.gemLyricHero,
                        secondary: "G.E.M. 邓紫棋 · 光年之外",
                        progress: 0.64,
                        artwork: .gemStarlight,
                        accent: PosterTheme.accent
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 11.5, style: .continuous)
                        .strokeBorder(PosterTheme.accent.opacity(0.80), lineWidth: 1.2)
                        .padding(-2.5)
                        .shadow(color: PosterTheme.accent.opacity(0.45), radius: 6)
                )
                .padding(.leading, 10)

                Spacer()

                // 右侧：Windows 11 标准系统托盘 + 两行时间日期
                HStack(spacing: 11) {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.75))

                    Text("中")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.88))

                    HStack(spacing: 8) {
                        Image(systemName: "wifi").font(.system(size: 12))
                        Image(systemName: "speaker.wave.2").font(.system(size: 12))
                        Image(systemName: "battery.100percent").font(.system(size: 13))
                    }
                    .foregroundStyle(.white.opacity(0.90))

                    VStack(alignment: .trailing, spacing: 1) {
                        Text("13:36")
                            .font(.system(size: 11.5, weight: .medium))
                            .monospacedDigit()
                        Text("2026/12/7")
                            .font(.system(size: 10.5, weight: .regular))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.78))
                    }
                    .foregroundStyle(.white.opacity(0.92))

                    Image(systemName: "bell")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.76))
                }
                .padding(.trailing, 16)
            }
        }
        .frame(height: 48) // Windows 11 标准 48px 任务栏高度
        .overlay(alignment: .top) {
            Rectangle().fill(Color.white.opacity(0.12)).frame(height: 0.7)
        }
    }
}

/// 海报 Win11 版：Windows 11 底部任务栏左侧常驻胶囊全景展示（2880×1620）
struct PosterWin11Taskbar: View {
    var body: some View {
        PosterFrame(
            pageIndex: "WIN 11",
            pageLabel: "Windows 11 任务栏定制版",
            glowOffset: CGSize(width: -40, height: 50),
            brandSubtitle: "Windows 11 原生任务栏音乐胶囊"
        ) {
            VStack(spacing: 24) {
                // 顶部标题区
                VStack(spacing: 10) {
                    Text("底部任务栏的左侧留白，同样流淌旋律")
                        .font(.system(size: 42, weight: .bold))
                        .foregroundStyle(.white)
                        .tracking(-0.5)
                    Text("专为 Windows 11 48px 任务栏量身打造 · 左侧常驻 36pt 双行胶囊 · 零遮挡居中应用图标")
                        .font(.system(size: 17))
                        .foregroundStyle(.white.opacity(0.66))
                }
                .padding(.top, 2)

                // Windows 11 实机桌面视窗（底部为真实 48px 任务栏，桌面上方为双向细节特写）
                VStack(spacing: 0) {
                    // Win11 暗黑 Bloom 风格桌面区
                    ZStack {
                        LinearGradient(
                            colors: [
                                Color(red: 0.04, green: 0.08, blue: 0.18),
                                Color(red: 0.07, green: 0.13, blue: 0.28),
                                Color(red: 0.05, green: 0.09, blue: 0.20)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )

                        // 模拟 Win11 暗黑蓝丝绸 Bloom 绽放光瓣
                        Ellipse()
                            .fill(
                                RadialGradient(
                                    colors: [PosterTheme.accent.opacity(0.32), PosterTheme.accentViolet.opacity(0.14), .clear],
                                    center: .center,
                                    startRadius: 20,
                                    endRadius: 340
                                )
                            )
                            .frame(width: 680, height: 300)
                            .rotationEffect(.degrees(-14))
                            .offset(x: 60, y: 20)

                        Ellipse()
                            .fill(
                                RadialGradient(
                                    colors: [Color(red: 0.18, green: 0.44, blue: 0.96).opacity(0.28), .clear],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: 240
                                )
                            )
                            .frame(width: 480, height: 220)
                            .rotationEffect(.degrees(18))
                            .offset(x: -180, y: -20)

                        // 从左下角 Win11 实机胶囊向上引出的精致 L 型引导虚线（精准闭环衔接上方特写卡片底边）
                        Canvas { ctx, size in
                            let startX: CGFloat = 158 // 左下角 296pt 胶囊的水平中心 (10 + 148)
                            let startY = size.height - 4
                            let midY = size.height - 44
                            let endY: CGFloat = 266 // 精准抵达下方特写卡片底边下方约 8pt 处
                            var path = Path()
                            path.move(to: CGPoint(x: startX, y: startY))
                            path.addLine(to: CGPoint(x: startX, y: midY))
                            path.addLine(to: CGPoint(x: size.width * 0.5, y: midY))
                            path.addLine(to: CGPoint(x: size.width * 0.5, y: endY))
                            ctx.stroke(
                                path,
                                with: .color(PosterTheme.accent.opacity(0.52)),
                                style: StrokeStyle(lineWidth: 1.15, dash: [4, 4])
                            )
                            // 起点与终点双圆点闭环呼应
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: startX - 3.5, y: startY - 3.5, width: 7, height: 7)),
                                with: .color(PosterTheme.accent.opacity(0.95))
                            )
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: size.width * 0.5 - 3.0, y: endY - 3.0, width: 6, height: 6)),
                                with: .color(PosterTheme.accent.opacity(0.95))
                            )
                        }

                        // 桌面上方居中特写视窗：展现 Win11 48px 高度独有的 36pt 双行双语 & 光学水波态
                        VStack(spacing: 16) {
                            Spacer().frame(height: 54)

                            HStack(spacing: 8) {
                                Circle().fill(PosterTheme.accent).frame(width: 6, height: 6)
                                Text("充分利用 Windows 11 48px 底部任务栏充裕高度 · 原生支持 36pt 双行胶囊")
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.86))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.black.opacity(0.44)))
                            .overlay(Capsule().strokeBorder(PosterTheme.accent.opacity(0.36), lineWidth: 0.8))

                            // 双态 1.5x 同比例细节放大卡片
                            VStack(spacing: 16) {
                                HStack {
                                    Text("1.5× 细节特写")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(PosterTheme.accent)
                                    Text("· 严格保持 296×36pt Win11 任务栏真实长宽比")
                                        .font(.system(size: 12))
                                        .foregroundStyle(.white.opacity(0.56))
                                    Spacer()
                                    Text("胶囊内直显中英双语  ·  悬停滚轮水波调音")
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(.white.opacity(0.58))
                                }

                                HStack(spacing: 24) {
                                    // 左：英文逐字 + 中文双语译文（36pt 双行优势）
                                    VStack(alignment: .leading, spacing: 9) {
                                        Win11AuraBarCapsule(
                                            width: 296,
                                            height: 36,
                                            mode: .dualLineLyrics(
                                                primary: PosterTheme.taylorLyricMain,
                                                secondary: PosterTheme.taylorLyricTrans,
                                                progress: 0.66,
                                                artwork: .taylorFearless,
                                                accent: PosterTheme.accentGold
                                            ),
                                            scale: 1.52
                                        )
                                        .shadow(color: PosterTheme.accentGold.opacity(0.22), radius: 14, y: 4)

                                        HStack(spacing: 6) {
                                            Image(systemName: "captions.bubble.fill")
                                                .font(.system(size: 10.5))
                                                .foregroundStyle(PosterTheme.accentGold)
                                            Text("双行逐字双语态 · Taylor Swift《Love Story》")
                                                .font(.system(size: 11.5, weight: .medium))
                                                .foregroundStyle(.white.opacity(0.66))
                                        }
                                    }

                                    // 右：Win11 36pt 光学水波调音态（54% 黄金水位，零重叠）
                                    VStack(alignment: .leading, spacing: 9) {
                                        Win11AuraBarCapsule(
                                            width: 296,
                                            height: 36,
                                            mode: .waterWaveVolume(level: 0.54, deviceName: "AirPods Pro"),
                                            scale: 1.52
                                        )
                                        .shadow(color: PosterTheme.accent.opacity(0.26), radius: 14, y: 4)

                                        HStack(spacing: 6) {
                                            Image(systemName: "waveform.path")
                                                .font(.system(size: 10.5))
                                                .foregroundStyle(PosterTheme.accent)
                                            Text("悬停滚轮调音态 · 双层光学水波物理反馈")
                                                .font(.system(size: 11.5, weight: .medium))
                                                .foregroundStyle(.white.opacity(0.66))
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 26)
                            .padding(.vertical, 22)
                            .frame(width: 976)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(Color(red: 0.05, green: 0.07, blue: 0.13).opacity(0.80))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(.white.opacity(0.15), lineWidth: 1)
                            )

                            Spacer()
                        }
                    }
                    .frame(height: 382)

                    // 真实 48px Windows 11 底部任务栏
                    RealWin11Taskbar()
                }
                .frame(width: 1180, height: 430)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(.white.opacity(0.18), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.55), radius: 28, y: 14)

                // 底部统一卖点徽章
                HStack(spacing: 14) {
                    FeatureBadgePill(icon: "dock.rectangle", text: "48px 任务栏左侧常驻")
                    FeatureBadgePill(icon: "text.bubble.fill", text: "36pt 胶囊直显双行歌词")
                    FeatureBadgePill(icon: "waveform.path", text: "悬停滚轮光学水波")
                    FeatureBadgePill(icon: "square.stack.3d.up.fill", text: "自动避让居中应用图标")
                }
                .padding(.bottom, 32)
            }
        }
    }
}

// MARK: - 离屏 2x Retina 无损 PNG 渲染入口

@MainActor
func renderPoster<V: View>(_ view: V, to outputURL: URL) throws {
    let renderer = ImageRenderer(content: view)
    renderer.scale = 2.0 // 1440x810 * 2 => 2880x1620 超清 Retina 无损 PNG
    guard let cgImage = renderer.cgImage else {
        throw NSError(domain: "MarketingRenderer", code: 1, userInfo: [NSLocalizedDescriptionKey: "无法生成 CGImage"])
    }
    let bitmapRep = NSBitmapImageRep(cgImage: cgImage)
    guard let pngData = bitmapRep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "MarketingRenderer", code: 2, userInfo: [NSLocalizedDescriptionKey: "无法编码 PNG"])
    }
    try pngData.write(to: outputURL, options: .atomic)
    print("✓ 已渲染: \(outputURL.lastPathComponent) (\(cgImage.width)x\(cgImage.height), \(pngData.count / 1024) KB)")
}

@main
struct MarketingRendererApp {
    static func main() {
        MainActor.assumeIsolated {
            let app = NSApplication.shared
            app.setActivationPolicy(.prohibited)

            let outDirPath = CommandLine.arguments.dropFirst().first
                ?? "/Users/fan/Documents/Project/AuraBar/assets/marketing"
            let outDir = URL(fileURLWithPath: outDirPath, isDirectory: true)

            do {
                try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
                try renderPoster(Poster01Hero(), to: outDir.appendingPathComponent("01_hero_banner.png"))
                try renderPoster(Poster02DualMode(), to: outDir.appendingPathComponent("02_dual_mode_switch.png"))
                try renderPoster(Poster03WaterWave(), to: outDir.appendingPathComponent("03_optical_waterwave_volume.png"))
                try renderPoster(Poster04ControlPanel(), to: outDir.appendingPathComponent("04_control_panel_showcase.png"))
                try renderPoster(MobilePoster01AppearanceAndModes(), to: outDir.appendingPathComponent("moments_01_appearance_and_modes.png"))
                try renderPoster(MobilePoster02WaterwaveAndPanel(), to: outDir.appendingPathComponent("moments_02_waterwave_and_panel.png"))
                try renderPoster(PosterWin11Taskbar(), to: outDir.appendingPathComponent("win11_taskbar_showcase.png"))
            } catch {
                fputs("渲染失败: \(error)\n", stderr)
                exit(1)
            }
        }
    }
}
