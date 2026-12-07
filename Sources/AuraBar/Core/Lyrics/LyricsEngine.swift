import Foundation
import Observation
import CryptoKit

public enum LyricsLoadStatus: Equatable, Sendable {
    case idle
    case loading
    case loaded
    case instrumental
    case notFound
}

/// 实时歌词引擎：负责多源查询、本地磁盘缓存、单曲偏移持久化及毫秒级当前行/逐字进度计算
@MainActor
@Observable
public final class LyricsEngine {
    public private(set) var status: LyricsLoadStatus = .idle
    public private(set) var document: LyricsDocument?
    public private(set) var activeLineIndex: Int?
    public private(set) var currentLineProgress: Double = 0
    public private(set) var timeOffset: TimeInterval = 0

    private let providers: [any LyricsProvider]
    private var fetchTask: Task<Void, Never>?
    private var currentTrackKey: String?
    private let cacheDirectory: URL
    private let offsetDefaultsKey = "AuraBar.LyricsOffsets.v1"

    public init(providers: [any LyricsProvider] = [LRCLIBLyricsProvider()]) {
        self.providers = providers
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        self.cacheDirectory = caches.appendingPathComponent("AuraBar/Lyrics", isDirectory: true)
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    public var currentLine: LyricLine? {
        guard let doc = document, let idx = activeLineIndex, doc.lines.indices.contains(idx) else {
            return nil
        }
        return doc.lines[idx]
    }

    public var nextLine: LyricLine? {
        guard let doc = document, let idx = activeLineIndex else { return nil }
        let nextIdx = idx + 1
        return doc.lines.indices.contains(nextIdx) ? doc.lines[nextIdx] : nil
    }

    /// 切换曲目时触发加载（自动先查本地缓存，再按序请求在线源）
    public func loadLyrics(for snapshot: MediaSnapshot?) {
        fetchTask?.cancel()
        activeLineIndex = nil
        currentLineProgress = 0

        guard let snapshot, snapshot.isActive else {
            currentTrackKey = nil
            document = nil
            status = .idle
            timeOffset = 0
            return
        }

        let trackKey = Self.makeTrackKey(for: snapshot)
        if trackKey == currentTrackKey, document != nil {
            return
        }

        currentTrackKey = trackKey
        timeOffset = loadSavedOffset(for: trackKey)

        // 1. 优先命中本地缓存
        if let cached = loadFromDiskCache(trackKey: trackKey) {
            self.document = cached
            self.status = cached.isInstrumental ? .instrumental : .loaded
            updatePlaybackPosition(snapshot.interpolatedPosition())
            return
        }

        self.document = nil
        self.status = .loading

        let query = LyricsQuery(
            trackKey: trackKey,
            title: snapshot.title,
            artist: snapshot.artist,
            album: snapshot.album,
            duration: snapshot.duration
        )

        let providers = self.providers
        fetchTask = Task { [weak self] in
            var found: LyricsDocument?
            for provider in providers {
                if Task.isCancelled { return }
                if let doc = try? await provider.fetchLyrics(for: query) {
                    found = doc
                    break
                }
            }
            guard !Task.isCancelled else { return }

            await MainActor.run {
                guard let self, self.currentTrackKey == trackKey else { return }
                if let found {
                    self.document = found
                    self.status = found.isInstrumental ? .instrumental : .loaded
                    self.saveToDiskCache(found, trackKey: trackKey)
                } else {
                    self.document = nil
                    self.status = .notFound
                }
            }
        }
    }

    /// 根据当前插值时间更新活跃歌词行与逐字扫光进度
    public func updatePlaybackPosition(_ position: TimeInterval) {
        guard let doc = document, doc.isSynced, !doc.lines.isEmpty else {
            activeLineIndex = nil
            currentLineProgress = 0
            return
        }

        let effectiveTime = position + timeOffset
        let idx = doc.activeLineIndex(at: effectiveTime)
        self.activeLineIndex = idx
        if let idx, doc.lines.indices.contains(idx) {
            self.currentLineProgress = doc.lines[idx].progress(at: effectiveTime)
        } else {
            self.currentLineProgress = 0
        }
    }

    /// 调整当前曲目的歌词时间偏移（单位：秒，正值代表歌词提前）
    public func adjustOffset(by delta: TimeInterval) {
        let updated = (round((timeOffset + delta) * 10) / 10)
        timeOffset = min(15.0, max(-15.0, updated))
        if let trackKey = currentTrackKey {
            saveOffset(timeOffset, for: trackKey)
        }
    }

    public func resetOffset() {
        timeOffset = 0
        if let trackKey = currentTrackKey {
            saveOffset(0, for: trackKey)
        }
    }

    /// 清除当前曲目的本地缓存并强制重新拉取
    public func reloadCurrentTrack(snapshot: MediaSnapshot?) {
        guard let snapshot else { return }
        let key = Self.makeTrackKey(for: snapshot)
        try? FileManager.default.removeItem(at: cacheFileURL(for: key))
        currentTrackKey = nil
        loadLyrics(for: snapshot)
    }

    // MARK: - 缓存与偏移持久化

    private static func makeTrackKey(for snapshot: MediaSnapshot) -> String {
        let base = "\(snapshot.title.lowercased())::\(snapshot.artist.lowercased())::\(Int(round(snapshot.duration)))"
        let digest = SHA256.hash(data: Data(base.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private func cacheFileURL(for trackKey: String) -> URL {
        cacheDirectory.appendingPathComponent("\(trackKey).json")
    }

    private func loadFromDiskCache(trackKey: String) -> LyricsDocument? {
        let url = cacheFileURL(for: trackKey)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(LyricsDocument.self, from: data)
    }

    private func saveToDiskCache(_ doc: LyricsDocument, trackKey: String) {
        let url = cacheFileURL(for: trackKey)
        if let data = try? JSONEncoder().encode(doc) {
            try? data.write(to: url, options: .atomic)
        }
    }

    private func loadSavedOffset(for trackKey: String) -> TimeInterval {
        let dict = UserDefaults.standard.dictionary(forKey: offsetDefaultsKey) as? [String: Double]
        return dict?[trackKey] ?? 0
    }

    private func saveOffset(_ value: TimeInterval, for trackKey: String) {
        var dict = (UserDefaults.standard.dictionary(forKey: offsetDefaultsKey) as? [String: Double]) ?? [:]
        if abs(value) < 0.01 {
            dict.removeValue(forKey: trackKey)
        } else {
            dict[trackKey] = value
        }
        UserDefaults.standard.set(dict, forKey: offsetDefaultsKey)
    }
}
