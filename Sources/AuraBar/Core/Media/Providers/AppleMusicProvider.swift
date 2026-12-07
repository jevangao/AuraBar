import Foundation
import AppKit

/// Apple Music 原生桥接实现
/// - 通过 DistributedNotificationCenter ("com.apple.Music.playerInfo") 毫秒级响应切歌与播控
/// - 仅在 Apple Music 正在运行时执行 AppleScript，绝不意外唤醒 Music.app
/// - 支持本地 artwork 原始字节提取 + iTunes Search API 封面兜底
public final class AppleMusicProvider: MediaSourceProvider, @unchecked Sendable {
    public let sourceID: MediaSourceID = .appleMusic
    public let priority: Int = 100

    private let scriptQueue = DispatchQueue(label: "com.aurabar.applemusic.script", qos: .userInitiated)
    private let lock = NSLock()
    private var notificationObserver: NSObjectProtocol?
    private var lastKnownTitle: String = ""
    private var lastKnownArtist: String = ""

    public init() {}

    public func startObserving(onChange: @escaping @Sendable () -> Void) {
        stopObserving()
        let observer = DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.Music.playerInfo"),
            object: nil,
            queue: nil
        ) { _ in
            onChange()
        }
        lock.lock()
        notificationObserver = observer
        lock.unlock()
    }

    public func stopObserving() {
        lock.lock()
        let observer = notificationObserver
        notificationObserver = nil
        lock.unlock()

        if let observer {
            DistributedNotificationCenter.default().removeObserver(observer)
        }
    }

    public func fetchSnapshot() async -> MediaSnapshot? {
        guard isMusicRunning() else {
            return nil
        }

        let script = """
        tell application id "com.apple.Music"
            set pState to player state as string
            if pState is "stopped" then
                return "stopped"
            end if
            try
                set t to current track
                set tID to ""
                try
                    set tID to persistent ID of t
                end try
                set tName to name of t
                set tArtist to artist of t
                set tAlbum to album of t
                set tDur to duration of t
                set tPos to player position
                set sep to character id 31
                return pState & sep & tID & sep & tName & sep & tArtist & sep & tAlbum & sep & (tDur as string) & sep & (tPos as string)
            on error
                return "stopped"
            end try
        end tell
        """

        guard let raw = await runAppleScriptString(script) else {
            return nil
        }

        let parts = raw.components(separatedBy: "\u{1F}")
        guard let stateStr = parts.first else { return nil }

        let state: PlaybackState
        switch stateStr.lowercased() {
        case "playing":
            state = .playing
        case "paused":
            state = .paused
        default:
            return nil
        }

        guard parts.count >= 7 else { return nil }
        let trackID = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
        let title = parts[2].trimmingCharacters(in: .whitespacesAndNewlines)
        let artist = parts[3].trimmingCharacters(in: .whitespacesAndNewlines)
        let album = parts[4].trimmingCharacters(in: .whitespacesAndNewlines)
        let duration = Self.parseLocalizedDouble(parts[5]) ?? 0
        let position = Self.parseLocalizedDouble(parts[6]) ?? 0

        guard !title.isEmpty else { return nil }

        lock.withLock {
            lastKnownTitle = title
            lastKnownArtist = artist
        }

        let stableID = trackID.isEmpty ? "\(title)::\(artist)" : trackID
        return MediaSnapshot(
            source: .appleMusic,
            state: state,
            trackID: stableID,
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            position: position,
            capturedAt: Date(),
            playbackRate: state == .playing ? 1.0 : 0.0
        )
    }

    public func fetchArtwork(for trackID: String) async -> Data? {
        guard isMusicRunning() else { return nil }

        // 1. 优先直接从 Apple Music 读取当前曲目的原始封面字节
        let artworkScript = """
        tell application id "com.apple.Music"
            try
                if (count of artworks of current track) > 0 then
                    return raw data of artwork 1 of current track
                end if
            end try
        end tell
        """
        if let localData = await runAppleScriptData(artworkScript),
           localData.count > 128,
           NSImage(data: localData) != nil {
            return localData
        }

        // 2. 流媒体无内嵌封面时，使用 iTunes Search API 拉取高清专辑封面
        let (title, artist) = lock.withLock { (lastKnownTitle, lastKnownArtist) }

        guard !title.isEmpty else { return nil }
        return await fetchFallbackArtworkFromITunes(title: title, artist: artist)
    }

    public func togglePlayPause() async {
        guard isMusicRunning() else { return }
        _ = await runAppleScriptString("""
        tell application id "com.apple.Music" to playpause
        """)
    }

    public func nextTrack() async {
        guard isMusicRunning() else { return }
        _ = await runAppleScriptString("""
        tell application id "com.apple.Music" to next track
        """)
    }

    public func previousTrack() async {
        guard isMusicRunning() else { return }
        _ = await runAppleScriptString("""
        tell application id "com.apple.Music" to previous track
        """)
    }

    public func seek(to position: TimeInterval) async {
        guard isMusicRunning() else { return }
        let safePos = max(0, position)
        let formatted = String(format: "%.3f", locale: Locale(identifier: "en_US_POSIX"), safePos)
        _ = await runAppleScriptString("""
        tell application id "com.apple.Music" to set player position to \(formatted)
        """)
    }

    // MARK: - 私有辅助

    private func isMusicRunning() -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: MediaSourceID.appleMusic.rawValue).isEmpty
    }

    private func runAppleScriptString(_ source: String) async -> String? {
        await withCheckedContinuation { continuation in
            scriptQueue.async {
                guard let script = NSAppleScript(source: source) else {
                    continuation.resume(returning: nil)
                    return
                }
                var errorDict: NSDictionary?
                let descriptor = script.executeAndReturnError(&errorDict)
                if errorDict != nil {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(returning: descriptor.stringValue)
            }
        }
    }

    private func runAppleScriptData(_ source: String) async -> Data? {
        await withCheckedContinuation { continuation in
            scriptQueue.async {
                guard let script = NSAppleScript(source: source) else {
                    continuation.resume(returning: nil)
                    return
                }
                var errorDict: NSDictionary?
                let descriptor = script.executeAndReturnError(&errorDict)
                if errorDict != nil {
                    continuation.resume(returning: nil)
                    return
                }
                let data = descriptor.data
                continuation.resume(returning: data.isEmpty ? nil : data)
            }
        }
    }

    /// 兼容某些地区小数点为逗号的 AppleScript 数值输出
    private static func parseLocalizedDouble(_ raw: String) -> Double? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let val = Double(trimmed) {
            return val
        }
        let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
        return Double(normalized)
    }

    private func fetchFallbackArtworkFromITunes(title: String, artist: String) async -> Data? {
        var components = URLComponents(string: "https://itunes.apple.com/search")
        let query = [title, artist].filter { !$0.isEmpty }.joined(separator: " ")
        components?.queryItems = [
            URLQueryItem(name: "term", value: query),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: "1")
        ]
        guard let url = components?.url else { return nil }

        struct ITunesResponse: Decodable {
            struct Item: Decodable {
                let artworkUrl100: String?
            }
            let results: [Item]
        }

        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 6
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            let decoded = try JSONDecoder().decode(ITunesResponse.self, from: data)
            guard let artStr = decoded.results.first?.artworkUrl100 else { return nil }
            let hiResStr = artStr.replacingOccurrences(of: "100x100", with: "300x300")
            guard let artURL = URL(string: hiResStr) else { return nil }
            let (imgData, imgResp) = try await URLSession.shared.data(from: artURL)
            guard (imgResp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            return imgData
        } catch {
            return nil
        }
    }
}
