import Foundation

/// 歌词查询请求参数
public struct LyricsQuery: Sendable {
    public let trackKey: String
    public let title: String
    public let artist: String
    public let album: String
    public let duration: TimeInterval

    public init(trackKey: String, title: String, artist: String, album: String, duration: TimeInterval) {
        self.trackKey = trackKey
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
    }
}

/// 可扩展歌词源协议（后续可继续扩展网易云 YRC、QQ QRC、本地 .lrc 文件夹等）
public protocol LyricsProvider: Sendable {
    var providerName: String { get }
    func fetchLyrics(for query: LyricsQuery) async throws -> LyricsDocument?
}

/// LRCLIB 开源同步歌词提供器（无需 API Key，支持精准匹配 + 模糊搜索兜底）
public struct LRCLIBLyricsProvider: LyricsProvider {
    public let providerName = "LRCLIB"

    private struct LRCLIBRecord: Decodable {
        let trackName: String?
        let artistName: String?
        let albumName: String?
        let duration: Double?
        let instrumental: Bool?
        let plainLyrics: String?
        let syncedLyrics: String?
    }

    public init() {}

    public func fetchLyrics(for query: LyricsQuery) async throws -> LyricsDocument? {
        let cleanedTitle = Self.normalizeTitle(query.title)
        let cleanedArtist = Self.normalizeArtist(query.artist)

        // 1. 尝试精准 /api/get
        if let exact = try await fetchExact(
            title: cleanedTitle,
            artist: cleanedArtist,
            album: query.album,
            duration: query.duration
        ) {
            if let doc = makeDocument(from: exact, query: query) {
                return doc
            }
        }

        // 2. 精准未命中或无同步歌词，尝试 /api/search 并择优匹配
        let candidates = try await fetchSearch(title: cleanedTitle, artist: cleanedArtist)
        if let best = selectBestCandidate(candidates, expectedDuration: query.duration),
           let doc = makeDocument(from: best, query: query) {
            return doc
        }

        // 3. 若歌名包含括号后缀，尝试用原始歌名再查一次
        if cleanedTitle != query.title {
            let fallbackCandidates = try await fetchSearch(title: query.title, artist: cleanedArtist)
            if let best = selectBestCandidate(fallbackCandidates, expectedDuration: query.duration),
               let doc = makeDocument(from: best, query: query) {
                return doc
            }
        }

        return nil
    }

    // MARK: - 网络请求

    private func fetchExact(
        title: String,
        artist: String,
        album: String,
        duration: TimeInterval
    ) async throws -> LRCLIBRecord? {
        var components = URLComponents(string: "https://lrclib.net/api/get")
        var items = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist)
        ]
        if !album.isEmpty {
            items.append(URLQueryItem(name: "album_name", value: album))
        }
        if duration > 0 {
            items.append(URLQueryItem(name: "duration", value: "\(Int(round(duration)))"))
        }
        components?.queryItems = items
        guard let url = components?.url else { return nil }

        var req = URLRequest(url: url)
        req.timeoutInterval = 8
        req.setValue("AuraBar/1.0 (macOS)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            return nil
        }
        return try JSONDecoder().decode(LRCLIBRecord.self, from: data)
    }

    private func fetchSearch(title: String, artist: String) async throws -> [LRCLIBRecord] {
        var components = URLComponents(string: "https://lrclib.net/api/search")
        var items = [URLQueryItem(name: "track_name", value: title)]
        if !artist.isEmpty {
            items.append(URLQueryItem(name: "artist_name", value: artist))
        }
        components?.queryItems = items
        guard let url = components?.url else { return [] }

        var req = URLRequest(url: url)
        req.timeoutInterval = 8
        req.setValue("AuraBar/1.0 (macOS)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            return []
        }
        return (try? JSONDecoder().decode([LRCLIBRecord].self, from: data)) ?? []
    }

    private func selectBestCandidate(_ records: [LRCLIBRecord], expectedDuration: TimeInterval) -> LRCLIBRecord? {
        guard !records.isEmpty else { return nil }

        // 优先挑有 syncedLyrics 的记录，再按时长接近程度排序
        let sorted = records.sorted { lhs, rhs in
            let lSynced = !(lhs.syncedLyrics?.isEmpty ?? true)
            let rSynced = !(rhs.syncedLyrics?.isEmpty ?? true)
            if lSynced != rSynced { return lSynced }

            if expectedDuration > 0 {
                let lDiff = abs((lhs.duration ?? 0) - expectedDuration)
                let rDiff = abs((rhs.duration ?? 0) - expectedDuration)
                return lDiff < rDiff
            }
            return false
        }
        return sorted.first
    }

    private func makeDocument(from record: LRCLIBRecord, query: LyricsQuery) -> LyricsDocument? {
        if record.instrumental == true {
            return LyricsDocument(
                trackKey: query.trackKey,
                sourceName: providerName,
                lines: [],
                isSynced: false,
                isInstrumental: true
            )
        }
        if let synced = record.syncedLyrics, !synced.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return LRCParser.parse(
                lrcText: synced,
                trackKey: query.trackKey,
                sourceName: providerName,
                trackDuration: query.duration
            )
        }
        if let plain = record.plainLyrics, !plain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return LRCParser.parse(
                lrcText: plain,
                trackKey: query.trackKey,
                sourceName: providerName,
                trackDuration: query.duration
            )
        }
        return nil
    }

    // MARK: - 曲名规范化（去除常见 feat. / Remastered 后缀提高命中率）

    private static func normalizeTitle(_ title: String) -> String {
        let patterns = [
            #"\s*[\(\[（【](?:feat\.?|ft\.?|with|remaster(?:ed)?|live|bonus track|deluxe)[^\)\]）】]*[\)\]）】]"#,
            #"\s*-\s*(?:remaster(?:ed)?|single version|radio edit).*$"#
        ]
        var result = title
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
                let range = NSRange(location: 0, length: (result as NSString).length)
                result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "")
            }
        }
        let trimmed = result.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? title : trimmed
    }

    private static func normalizeArtist(_ artist: String) -> String {
        let parts = artist.components(separatedBy: CharacterSet(charactersIn: ",&/"))
        let first = parts.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? artist
        return first.isEmpty ? artist : first
    }
}
