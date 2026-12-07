import Foundation
import AppKit

/// 支持的音乐播放器来源标识（便于后续扩展 Spotify / 网易云 / QQ 音乐 / 浏览器等）
public enum MediaSourceID: String, CaseIterable, Codable, Sendable {
    case appleMusic = "com.apple.Music"
    case spotify = "com.spotify.client"
    case neteaseMusic = "com.netease.163music"
    case qqMusic = "com.tencent.QQMusicMac"
    case browser = "browser.generic"

    public var displayName: String {
        switch self {
        case .appleMusic: return "Apple Music"
        case .spotify: return "Spotify"
        case .neteaseMusic: return "网易云音乐"
        case .qqMusic: return "QQ 音乐"
        case .browser: return "浏览器媒体"
        }
    }

    public var symbolName: String {
        switch self {
        case .appleMusic: return "music.note"
        case .spotify: return "dot.radiowaves.left.and.right"
        case .neteaseMusic: return "opticaldisc"
        case .qqMusic: return "music.quarternote.3"
        case .browser: return "globe"
        }
    }
}

/// 播放器运行与播放状态
public enum PlaybackState: String, Equatable, Sendable {
    case playing
    case paused
    case stopped
    case unavailable
}

/// 跨播放器统一的曲目与进度快照
public struct MediaSnapshot: Equatable, Sendable {
    public let source: MediaSourceID
    public let state: PlaybackState
    /// 曲目稳定唯一标识（用于歌词缓存、封面缓存和切歌判定）
    public let trackID: String
    public let title: String
    public let artist: String
    public let album: String
    /// 总时长（秒）
    public let duration: TimeInterval
    /// 采样时的播放位置（秒）
    public let position: TimeInterval
    /// 采样时间戳（单调递增参考点）
    public let capturedAt: Date
    /// 播放倍速（默认 1.0）
    public let playbackRate: Double

    public init(
        source: MediaSourceID,
        state: PlaybackState,
        trackID: String,
        title: String,
        artist: String,
        album: String,
        duration: TimeInterval,
        position: TimeInterval,
        capturedAt: Date = Date(),
        playbackRate: Double = 1.0
    ) {
        self.source = source
        self.state = state
        self.trackID = trackID
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = max(0, duration)
        self.position = max(0, position)
        self.capturedAt = capturedAt
        self.playbackRate = playbackRate
    }

    public var isActive: Bool {
        !title.isEmpty && (state == .playing || state == .paused)
    }

    /// 计算任意时刻的插值进度，实现毫秒级丝滑歌词同步
    public func interpolatedPosition(at date: Date = Date()) -> TimeInterval {
        guard state == .playing else {
            return min(position, duration > 0 ? duration : position)
        }
        let elapsed = max(0, date.timeIntervalSince(capturedAt)) * playbackRate
        let estimated = position + elapsed
        if duration > 0 {
            return min(estimated, duration)
        }
        return estimated
    }

    /// 曲目内容是否相同（忽略时间进度变化）
    public func isSameTrack(as other: MediaSnapshot?) -> Bool {
        guard let other else { return false }
        if !trackID.isEmpty && !other.trackID.isEmpty {
            return source == other.source && trackID == other.trackID
        }
        return source == other.source && title == other.title && artist == other.artist
    }
}
