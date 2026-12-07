import Testing
@testable import AuraBar

@Suite("LRCParser 歌词解析与时间轴匹配测试")
struct LRCParserTests {
    @Test("标准 LRC 与双语同时间戳自动合并")
    func testStandardAndBilingualLRC() {
        let sample = """
        [ti:Test Song]
        [00:10.50]Hello from the other side
        [00:10.50]来自彼岸的问候
        [00:15.00]I must have called a thousand times
        [00:15.02]我一定打过上千次电话
        """

        let doc = LRCParser.parse(lrcText: sample, trackKey: "k1", sourceName: "Test", trackDuration: 30)
        #expect(doc.isSynced == true)
        #expect(doc.lines.count == 2)
        #expect(doc.lines[0].text == "Hello from the other side")
        #expect(doc.lines[0].translation == "来自彼岸的问候")
        #expect(doc.lines[1].text == "I must have called a thousand times")
        #expect(doc.lines[1].translation == "我一定打过上千次电话")

        #expect(doc.activeLineIndex(at: 5.0) == nil)
        #expect(doc.activeLineIndex(at: 10.5) == 0)
        #expect(doc.activeLineIndex(at: 14.9) == 0)
        #expect(doc.activeLineIndex(at: 16.0) == 1)
    }

    @Test("增强逐字 LRC 解析与逐字进度计算")
    func testEnhancedWordByWordLRC() {
        let sample = """
        [00:01.00]<00:01.00>你<00:02.00>好<00:03.00>世界
        [00:05.00]下一句
        """

        let doc = LRCParser.parse(lrcText: sample, trackKey: "k2", sourceName: "Test", trackDuration: 20)
        #expect(doc.lines.count == 2)
        let first = doc.lines[0]
        #expect(first.text == "你好世界")
        #expect(first.words.count == 3)

        let pStart = first.progress(at: 1.0)
        let pMid = first.progress(at: 2.0)
        let pEnd = first.progress(at: 5.0)
        #expect(pStart == 0)
        #expect(pMid > 0.2 && pMid < 0.35)
        #expect(pEnd == 1.0)
    }

    @Test("多时间戳复用与全局 offset 处理")
    func testMultiTimestampAndOffset() {
        let sample = """
        [offset:500]
        [00:01.00][00:10.00]副歌重复
        """

        let doc = LRCParser.parse(lrcText: sample, trackKey: "k3", sourceName: "Test", trackDuration: 20)
        #expect(doc.lines.count == 2)
        #expect(abs(doc.lines[0].startTime - 1.5) < 0.01)
        #expect(abs(doc.lines[1].startTime - 10.5) < 0.01)
    }
}
