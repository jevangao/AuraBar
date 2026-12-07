import Foundation
import AppKit
import Observation

/// 多媒体源聚合调度器
/// 负责按活跃状态自动选择主播放器、低频校时 + 高频本地插值、封面异步缓存与控制路由
@MainActor
@Observable
public final class MediaAggregator {
    public private(set) var currentSnapshot: MediaSnapshot?
    public private(set) var artworkImage: NSImage?
    public private(set) var interpolatedPosition: TimeInterval = 0
    public private(set) var activeSourceID: MediaSourceID?

    /// 当曲目切换时通知外部（例如触发歌词引擎加载）
    public var onTrackChanged: ((MediaSnapshot?) -> Void)?

    private let providers: [any MediaSourceProvider]
    private var syncTimer: Timer?
    private var tickTimer: Timer?
    private var isRefreshing = false
    private var artworkTask: Task<Void, Never>?
    private var lastArtworkTrackKey: String?

    public init(providers: [any MediaSourceProvider]) {
        self.providers = providers.sorted { $0.priority > $1.priority }
    }

    public func start() {
        for provider in providers {
            provider.startObserving { [weak self] in
                Task { @MainActor [weak self] in
                    await self?.refreshNow()
                }
            }
        }

        // 初次同步
        Task { [weak self] in
            await self?.refreshNow()
        }

        // 每 1.2 秒与活跃播放器校准一次播放位置与状态，防止拖拽进度或外部控制导致飘移
        syncTimer?.invalidate()
        syncTimer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.refreshNow()
            }
        }

        // 每 0.05 秒（20Hz）更新本地插值进度，兼顾毫秒级歌词跟手与极低 CPU 占用
        tickTimer?.invalidate()
        tickTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.updateInterpolatedPosition()
            }
        }
    }

    public func stop() {
        syncTimer?.invalidate()
        syncTimer = nil
        tickTimer?.invalidate()
        tickTimer = nil
        artworkTask?.cancel()
        for provider in providers {
            provider.stopObserving()
        }
    }

    public func refreshNow() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        var snapshots: [MediaSnapshot] = []
        for provider in providers {
            if let snapshot = await provider.fetchSnapshot() {
                snapshots.append(snapshot)
            }
        }

        // 优先选择正在播放的源；其次选择最近处于暂停状态的源
        let chosen = snapshots.first(where: { $0.state == .playing })
            ?? snapshots.first(where: { $0.state == .paused && $0.isActive })

        applySnapshot(chosen)
    }

    // MARK: - 播放控制转发

    public func togglePlayPause() {
        guard let provider = activeProvider() else { return }
        Task {
            await provider.togglePlayPause()
            try? await Task.sleep(for: .milliseconds(120))
            await refreshNow()
        }
    }

    public func nextTrack() {
        guard let provider = activeProvider() else { return }
        Task {
            await provider.nextTrack()
            try? await Task.sleep(for: .milliseconds(180))
            await refreshNow()
        }
    }

    public func previousTrack() {
        guard let provider = activeProvider() else { return }
        Task {
            await provider.previousTrack()
            try? await Task.sleep(for: .milliseconds(180))
            await refreshNow()
        }
    }

    public func seek(to position: TimeInterval) {
        guard let provider = activeProvider(), let snapshot = currentSnapshot else { return }
        let clamped = min(max(0, position), snapshot.duration)
        self.interpolatedPosition = clamped
        Task {
            await provider.seek(to: clamped)
            try? await Task.sleep(for: .milliseconds(120))
            await refreshNow()
        }
    }

    // MARK: - 内部状态更新

    private func activeProvider() -> (any MediaSourceProvider)? {
        if let activeID = activeSourceID ?? currentSnapshot?.source,
           let matched = providers.first(where: { $0.sourceID == activeID }) {
            return matched
        }
        return providers.first
    }

    private func applySnapshot(_ snapshot: MediaSnapshot?) {
        let previous = currentSnapshot
        let trackChanged = !(snapshot?.isSameTrack(as: previous) ?? (previous == nil))

        self.currentSnapshot = snapshot
        self.activeSourceID = snapshot?.source
        updateInterpolatedPosition()

        if trackChanged {
            onTrackChanged?(snapshot)
            loadArtworkIfNeeded(for: snapshot)
        }
    }

    private func updateInterpolatedPosition() {
        guard let snapshot = currentSnapshot else {
            interpolatedPosition = 0
            return
        }
        interpolatedPosition = snapshot.interpolatedPosition()
    }

    private func loadArtworkIfNeeded(for snapshot: MediaSnapshot?) {
        artworkTask?.cancel()
        guard let snapshot, snapshot.isActive else {
            lastArtworkTrackKey = nil
            artworkImage = nil
            return
        }

        let key = "\(snapshot.source.rawValue)::\(snapshot.trackID)::\(snapshot.title)"
        if key == lastArtworkTrackKey, artworkImage != nil {
            return
        }
        lastArtworkTrackKey = key

        guard let provider = providers.first(where: { $0.sourceID == snapshot.source }) else {
            artworkImage = nil
            return
        }

        artworkTask = Task { [weak self] in
            let data = await provider.fetchArtwork(for: snapshot.trackID)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self, self.lastArtworkTrackKey == key else { return }
                if let data, let image = NSImage(data: data) {
                    self.artworkImage = image
                } else {
                    self.artworkImage = nil
                }
            }
        }
    }
}
