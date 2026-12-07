import Foundation

/// 支持标准 LRC、多时间戳复用、增强逐字 LRC (<mm:ss.xx>) 及同时间戳双语翻译合并的解析器
public enum LRCParser {
    private struct RawEntry {
        let startTime: TimeInterval
        let text: String
        let words: [LyricWordToken]
        let order: Int
    }

    private static let lineTagRegex = try! NSRegularExpression(
        pattern: #"\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]"#
    )
    private static let wordTagRegex = try! NSRegularExpression(
        pattern: #"<(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?>"#
    )
    private static let offsetTagRegex = try! NSRegularExpression(
        pattern: #"\[offset:\s*([+-]?\d+)\s*\]"#,
        options: [.caseInsensitive]
    )

    public static func parse(
        lrcText: String,
        trackKey: String,
        sourceName: String,
        trackDuration: TimeInterval = 0
    ) -> LyricsDocument {
        let rawLines = lrcText.components(separatedBy: .newlines)
        var globalOffsetSeconds: TimeInterval = 0
        var entries: [RawEntry] = []
        var orderCounter = 0

        for rawLine in rawLines {
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }

            // 解析全局 [offset:ms] 标签
            let nsLine = trimmed as NSString
            let fullRange = NSRange(location: 0, length: nsLine.length)
            if let offsetMatch = offsetTagRegex.firstMatch(in: trimmed, range: fullRange),
               let ms = Double(nsLine.substring(with: offsetMatch.range(at: 1))) {
                globalOffsetSeconds = ms / 1000.0
                continue
            }

            let matches = lineTagRegex.matches(in: trimmed, range: fullRange)
            guard !matches.isEmpty else { continue }

            // 提取最后一个时间戳后的正文
            let lastEnd = matches.last!.range.location + matches.last!.range.length
            let content = nsLine.substring(from: lastEnd).trimmingCharacters(in: .whitespaces)
            guard !content.isEmpty else { continue }

            let (plainText, wordTokens) = parseEnhancedWords(content: content, offset: globalOffsetSeconds)
            guard !plainText.isEmpty else { continue }

            for match in matches {
                if let timestamp = extractTimestamp(from: nsLine, match: match) {
                    let adjusted = max(0, timestamp + globalOffsetSeconds)
                    entries.append(RawEntry(
                        startTime: adjusted,
                        text: plainText,
                        words: wordTokens,
                        order: orderCounter
                    ))
                    orderCounter += 1
                }
            }
        }

        // 无有效时间戳时，降级为纯文本非同步歌词
        if entries.isEmpty {
            let plainLines = rawLines
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty && !$0.hasPrefix("[") }
                .enumerated()
                .map { idx, text in
                    LyricLine(id: idx, startTime: 0, endTime: 0, text: text)
                }
            return LyricsDocument(
                trackKey: trackKey,
                sourceName: sourceName,
                lines: plainLines,
                isSynced: false
            )
        }

        entries.sort { lhs, rhs in
            if abs(lhs.startTime - rhs.startTime) < 0.001 {
                return lhs.order < rhs.order
            }
            return lhs.startTime < rhs.startTime
        }

        // 合并同时间戳（差值 <= 0.08s）的双语翻译行
        var merged: [(start: TimeInterval, text: String, translation: String?, words: [LyricWordToken])] = []
        for entry in entries {
            if let last = merged.last,
               abs(entry.startTime - last.start) <= 0.08,
               last.translation == nil,
               entry.text != last.text {
                merged[merged.count - 1].translation = entry.text
            } else {
                merged.append((entry.startTime, entry.text, nil, entry.words))
            }
        }

        // 推算每行与每个字的结束时间
        var result: [LyricLine] = []
        for idx in merged.indices {
            let item = merged[idx]
            let nextStart: TimeInterval
            if idx + 1 < merged.count {
                nextStart = merged[idx + 1].start
            } else if trackDuration > item.start {
                nextStart = min(trackDuration, item.start + 8.0)
            } else {
                nextStart = item.start + 5.0
            }

            let lineEnd = max(item.start + 0.4, nextStart)
            let finalizedWords = finalizeWordEndTimes(item.words, lineEnd: lineEnd)
            result.append(LyricLine(
                id: idx,
                startTime: item.start,
                endTime: lineEnd,
                text: item.text,
                translation: item.translation,
                words: finalizedWords
            ))
        }

        return LyricsDocument(
            trackKey: trackKey,
            sourceName: sourceName,
            lines: result,
            isSynced: true
        )
    }

    // MARK: - 私有解析逻辑

    private static func extractTimestamp(from text: NSString, match: NSTextCheckingResult) -> TimeInterval? {
        guard let minVal = Double(text.substring(with: match.range(at: 1))),
              let secVal = Double(text.substring(with: match.range(at: 2))) else {
            return nil
        }
        var fracVal = 0.0
        let fracRange = match.range(at: 3)
        if fracRange.location != NSNotFound {
            let fracStr = text.substring(with: fracRange)
            if let raw = Double(fracStr) {
                switch fracStr.count {
                case 1: fracVal = raw / 10.0
                case 2: fracVal = raw / 100.0
                default: fracVal = raw / 1000.0
                }
            }
        }
        return minVal * 60.0 + secVal + fracVal
    }

    private static func parseEnhancedWords(content: String, offset: TimeInterval) -> (String, [LyricWordToken]) {
        let ns = content as NSString
        let fullRange = NSRange(location: 0, length: ns.length)
        let matches = wordTagRegex.matches(in: content, range: fullRange)
        guard !matches.isEmpty else {
            return (content, [])
        }

        var tokens: [LyricWordToken] = []
        var fullText = ""
        for idx in matches.indices {
            let match = matches[idx]
            guard let start = extractTimestamp(from: ns, match: match) else { continue }
            let textStart = match.range.location + match.range.length
            let textEnd = (idx + 1 < matches.count) ? matches[idx + 1].range.location : ns.length
            guard textEnd > textStart else { continue }
            let segment = ns.substring(with: NSRange(location: textStart, length: textEnd - textStart))
            fullText += segment
            tokens.append(LyricWordToken(
                id: tokens.count,
                startTime: max(0, start + offset),
                endTime: max(0, start + offset),
                text: segment
            ))
        }

        return (fullText.trimmingCharacters(in: .whitespaces), tokens)
    }

    private static func finalizeWordEndTimes(_ words: [LyricWordToken], lineEnd: TimeInterval) -> [LyricWordToken] {
        guard !words.isEmpty else { return [] }
        return words.indices.map { idx in
            let w = words[idx]
            let end = (idx + 1 < words.count) ? max(w.startTime + 0.05, words[idx + 1].startTime) : max(w.startTime + 0.1, lineEnd)
            return LyricWordToken(id: w.id, startTime: w.startTime, endTime: end, text: w.text)
        }
    }
}
