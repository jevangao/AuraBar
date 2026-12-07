import Foundation

/// 逐字歌词中的单个字/词时间片
public struct LyricWordToken: Identifiable, Equatable, Codable, Sendable {
    public let id: Int
    public let startTime: TimeInterval
    public let endTime: TimeInterval
    public let text: String

    public init(id: Int, startTime: TimeInterval, endTime: TimeInterval, text: String) {
        self.id = id
        self.startTime = startTime
        self.endTime = max(startTime, endTime)
        self.text = text
    }
}

/// 单行歌词（兼容逐行、逐字增强 LRC 及双语翻译）
public struct LyricLine: Identifiable, Equatable, Codable, Sendable {
    public let id: Int
    public let startTime: TimeInterval
    public let endTime: TimeInterval
    public let text: String
    public let translation: String?
    public let words: [LyricWordToken]

    public init(
        id: Int,
        startTime: TimeInterval,
        endTime: TimeInterval,
        text: String,
        translation: String? = nil,
        words: [LyricWordToken] = []
    ) {
        self.id = id
        self.startTime = startTime
        self.endTime = max(startTime, endTime)
        self.text = text
        self.translation = translation
        self.words = words
    }

    /// 计算在指定时刻当前行的逐字高亮进度（0.0 ~ 1.0）
    public func progress(at time: TimeInterval) -> Double {
        if time <= startTime { return 0 }
        if !words.isEmpty {
            guard let totalChars = words.reduce(0, { $0 + $1.text.count }) as Int?, totalChars > 0 else {
                return linearProgress(at: time)
            }
            var completedChars = 0.0
            for word in words {
                if time >= word.endTime {
                    completedChars += Double(word.text.count)
                } else if time > word.startTime {
                    let span = max(0.05, word.endTime - word.startTime)
                    let fraction = min(1, max(0, (time - word.startTime) / span))
                    completedChars += Double(word.text.count) * fraction
                    break
                } else {
                    break
                }
            }
            return min(1, max(0, completedChars / Double(totalChars)))
        }
        return linearProgress(at: time)
    }

    private func linearProgress(at time: TimeInterval) -> Double {
        let span = max(0.3, endTime - startTime)
        return min(1, max(0, (time - startTime) / span))
    }
}

/// 完整歌词文档
public struct LyricsDocument: Equatable, Codable, Sendable {
    public let trackKey: String
    public let sourceName: String
    public let lines: [LyricLine]
    public let isSynced: Bool
    public let isInstrumental: Bool

    public init(
        trackKey: String,
        sourceName: String,
        lines: [LyricLine],
        isSynced: Bool,
        isInstrumental: Bool = false
    ) {
        self.trackKey = trackKey
        self.sourceName = sourceName
        self.lines = lines
        self.isSynced = isSynced
        self.isInstrumental = isInstrumental
    }

    /// 查找指定时刻对应的活跃歌词行索引
    public func activeLineIndex(at time: TimeInterval) -> Int? {
        guard isSynced, !lines.isEmpty else { return nil }
        var low = 0
        var high = lines.count - 1
        var result: Int?

        while low <= high {
            let mid = (low + high) / 2
            if lines[mid].startTime <= time {
                result = mid
                low = mid + 1
            } else {
                high = mid - 1
            }
        }
        return result
    }
}
