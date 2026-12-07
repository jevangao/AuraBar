import Foundation
import AppKit
import SwiftUI
import Observation

/// AuraBar 全局唯一数据源，驱动菜单栏模式与悬浮模式两套外壳共享同一内核
@MainActor
@Observable
public final class AppState {
    // 核心子系统
    public let audioManager: CoreAudioManager
    public let mediaAggregator: MediaAggregator
    public let lyricsEngine: LyricsEngine

    // MARK: - 持久化显示偏好

    public var displayMode: DisplayMode {
        didSet {
            UserDefaults.standard.set(displayMode.rawValue, forKey: Keys.displayMode)
            onLayoutRequirementChanged?()
        }
    }

    public var floatingAnchor: FloatingAnchorStyle {
        didSet {
            UserDefaults.standard.set(floatingAnchor.rawValue, forKey: Keys.floatingAnchor)
            onLayoutRequirementChanged?()
        }
    }

    public var capsuleWidthPreset: CapsuleWidthPreset {
        didSet {
            UserDefaults.standard.set(capsuleWidthPreset.rawValue, forKey: Keys.capsuleWidthPreset)
            onLayoutRequirementChanged?()
        }
    }

    public var showLyricsInCapsule: Bool {
        didSet {
            UserDefaults.standard.set(showLyricsInCapsule, forKey: Keys.showLyricsInCapsule)
        }
    }

    public var showTranslation: Bool {
        didSet {
            UserDefaults.standard.set(showTranslation, forKey: Keys.showTranslation)
        }
    }

    public var keepTrayIconInFloatingMode: Bool {
        didSet {
            UserDefaults.standard.set(keepTrayIconInFloatingMode, forKey: Keys.keepTrayIcon)
            onLayoutRequirementChanged?()
        }
    }

    // MARK: - 交互与视觉瞬时状态

    public var isHoveringCapsule: Bool = false
    public var isPanelPresented: Bool = false
    public private(set) var isShowingVolumeOverlay: Bool = false
    /// 滚轮/音量变化瞬时注入的水波物理冲量（用于驱动水波振幅与倾斜）
    public private(set) var volumePulseToken: UInt64 = 0
    public private(set) var lastVolumeDelta: Double = 0
    /// 从当前专辑封面提取的主题色，让水波与歌词高亮随音乐流动
    public private(set) var accentColor: Color = Color(red: 0.34, green: 0.68, blue: 0.98)

    /// 宿主协调器回调：当模式、宽度或托盘图标配置变化时通知刷新窗口容器
    public var onLayoutRequirementChanged: (() -> Void)?

    private var volumeOverlayDismissTask: Task<Void, Never>?
    private var lyricsSyncTimer: Timer?

    private enum Keys {
        static let displayMode = "AuraBar.displayMode"
        static let floatingAnchor = "AuraBar.floatingAnchor"
        static let capsuleWidthPreset = "AuraBar.capsuleWidthPreset"
        static let showLyricsInCapsule = "AuraBar.showLyricsInCapsule"
        static let showTranslation = "AuraBar.showTranslation"
        static let keepTrayIcon = "AuraBar.keepTrayIconInFloatingMode"
        static let floatingOriginX = "AuraBar.floatingOriginX"
        static let floatingOriginY = "AuraBar.floatingOriginY"
    }

    public init() {
        self.audioManager = CoreAudioManager()
        // 媒体源注册表：第一版内置 Apple Music，后续在此按优先级追加 Spotify / 网易云 / QQ 音乐 / 浏览器桥接即可
        self.mediaAggregator = MediaAggregator(providers: [
            AppleMusicProvider()
        ])
        self.lyricsEngine = LyricsEngine(providers: [
            LRCLIBLyricsProvider()
        ])

        let defaults = UserDefaults.standard
        // 默认以「悬浮灵动模式 + 顶部菜单栏居中吸附」启动，并可一键切换进系统菜单栏
        if let rawMode = defaults.string(forKey: Keys.displayMode),
           let mode = DisplayMode(rawValue: rawMode) {
            self.displayMode = mode
        } else {
            self.displayMode = .floating
        }

        if let rawAnchor = defaults.string(forKey: Keys.floatingAnchor),
           let anchor = FloatingAnchorStyle(rawValue: rawAnchor) {
            self.floatingAnchor = anchor
        } else {
            self.floatingAnchor = .topMenuBarCenter
        }

        if let rawPreset = defaults.string(forKey: Keys.capsuleWidthPreset),
           let preset = CapsuleWidthPreset(rawValue: rawPreset) {
            self.capsuleWidthPreset = preset
        } else {
            self.capsuleWidthPreset = .standard
        }

        self.showLyricsInCapsule = defaults.object(forKey: Keys.showLyricsInCapsule) as? Bool ?? true
        self.showTranslation = defaults.object(forKey: Keys.showTranslation) as? Bool ?? true
        self.keepTrayIconInFloatingMode = defaults.object(forKey: Keys.keepTrayIcon) as? Bool ?? true

        bindSubsystems()
    }

    public func start() {
        mediaAggregator.start()
        lyricsSyncTimer?.invalidate()
        lyricsSyncTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.lyricsEngine.updatePlaybackPosition(self.mediaAggregator.interpolatedPosition)
                self.updateAccentColorIfNeeded()
            }
        }
    }

    public func stop() {
        lyricsSyncTimer?.invalidate()
        lyricsSyncTimer = nil
        volumeOverlayDismissTask?.cancel()
        mediaAggregator.stop()
        audioManager.stop()
    }

    // MARK: - 交互动作

    /// 滚轮调音量入口（正值增大音量，负值减小音量）
    public func handleScrollVolume(deltaY: CGFloat, isPreciseTrackpad: Bool) {
        let sensitivity: Float = isPreciseTrackpad ? 0.0045 : 0.032
        let delta = Float(deltaY) * sensitivity
        guard abs(delta) > 0.0005 else { return }
        audioManager.adjustVolume(by: delta)
    }

    public func switchDisplayMode(to mode: DisplayMode) {
        guard displayMode != mode else { return }
        isPanelPresented = false
        displayMode = mode
    }

    public func toggleDisplayMode() {
        switchDisplayMode(to: displayMode == .menuBar ? .floating : .menuBar)
    }

    public func snapFloatingToMenuBarCenter() {
        displayMode = .floating
        floatingAnchor = .topMenuBarCenter
    }

    // MARK: - 悬浮坐标持久化

    public var savedFloatingOrigin: CGPoint? {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: Keys.floatingOriginX) != nil,
              defaults.object(forKey: Keys.floatingOriginY) != nil else {
            return nil
        }
        return CGPoint(
            x: defaults.double(forKey: Keys.floatingOriginX),
            y: defaults.double(forKey: Keys.floatingOriginY)
        )
    }

    public func saveFloatingOrigin(_ origin: CGPoint) {
        let defaults = UserDefaults.standard
        defaults.set(Double(origin.x), forKey: Keys.floatingOriginX)
        defaults.set(Double(origin.y), forKey: Keys.floatingOriginY)
        if floatingAnchor != .freePosition {
            floatingAnchor = .freePosition
        }
    }

    // MARK: - 内部联动

    private var lastExtractedArtwork: ObjectIdentifier?

    private func bindSubsystems() {
        audioManager.onVolumeChanged = { [weak self] oldVal, newVal in
            guard let self else { return }
            self.triggerVolumeWave(delta: Double(newVal - oldVal))
        }

        mediaAggregator.onTrackChanged = { [weak self] snapshot in
            guard let self else { return }
            self.lyricsEngine.loadLyrics(for: snapshot)
            if snapshot == nil {
                self.accentColor = Color(red: 0.34, green: 0.68, blue: 0.98)
                self.lastExtractedArtwork = nil
            }
        }
    }

    private func triggerVolumeWave(delta: Double) {
        lastVolumeDelta = delta
        volumePulseToken &+= 1
        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
            isShowingVolumeOverlay = true
        }

        volumeOverlayDismissTask?.cancel()
        volumeOverlayDismissTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(1650))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.35)) {
                    self?.isShowingVolumeOverlay = false
                }
            }
        }
    }

    private func updateAccentColorIfNeeded() {
        guard let image = mediaAggregator.artworkImage else { return }
        let id = ObjectIdentifier(image)
        guard id != lastExtractedArtwork else { return }
        lastExtractedArtwork = id
        if let extracted = Self.extractVibrantColor(from: image) {
            withAnimation(.easeInOut(duration: 0.6)) {
                self.accentColor = extracted
            }
        }
    }

    /// 从专辑封面缩略采样提取柔和的高饱和主题色
    private static func extractVibrantColor(from image: NSImage) -> Color? {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }
        let sampleSize = 12
        var pixels = [UInt8](repeating: 0, count: sampleSize * sampleSize * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: sampleSize,
            height: sampleSize,
            bitsPerComponent: 8,
            bytesPerRow: sampleSize * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        ctx.interpolationQuality = .low
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: sampleSize, height: sampleSize))

        var rSum = 0.0
        var gSum = 0.0
        var bSum = 0.0
        var weightSum = 0.0

        for idx in stride(from: 0, to: pixels.count, by: 4) {
            let r = Double(pixels[idx]) / 255.0
            let g = Double(pixels[idx + 1]) / 255.0
            let b = Double(pixels[idx + 2]) / 255.0
            let maxC = max(r, g, b)
            let minC = min(r, g, b)
            let sat = maxC > 0 ? (maxC - minC) / maxC : 0
            // 偏向明亮且有色彩倾向的像素，避开死黑与死白
            let luma = 0.299 * r + 0.587 * g + 0.114 * b
            let weight = (sat * 1.8 + 0.2) * (luma > 0.12 && luma < 0.92 ? 1.0 : 0.2)
            rSum += r * weight
            gSum += g * weight
            bSum += b * weight
            weightSum += weight
        }

        guard weightSum > 0 else { return nil }
        let nsColor = NSColor(
            calibratedRed: rSum / weightSum,
            green: gSum / weightSum,
            blue: bSum / weightSum,
            alpha: 1.0
        )
        var h: CGFloat = 0, s: CGFloat = 0, v: CGFloat = 0, a: CGFloat = 0
        nsColor.getHue(&h, saturation: &s, brightness: &v, alpha: &a)
        let boosted = NSColor(
            calibratedHue: h,
            saturation: min(0.85, max(0.45, s * 1.15)),
            brightness: min(0.96, max(0.62, v * 1.15)),
            alpha: 1.0
        )
        return Color(nsColor: boosted)
    }
}
