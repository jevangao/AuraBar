import Foundation
import AppKit

/// 可扩展音乐播放器桥接协议
/// 后续新增 Spotify、网易云音乐、QQ 音乐、浏览器媒体时，只需实现本协议并注册到 MediaAggregator 即可
public protocol MediaSourceProvider: AnyObject, Sendable {
    var sourceID: MediaSourceID { get }
    /// 优先级（数值越大越优先，在多个播放器同时打开但仅一个暂停时用于决策）
    var priority: Int { get }

    /// 开始监听系统通知/事件，当播放器状态发生瞬时变化时回调
    func startObserving(onChange: @escaping @Sendable () -> Void)
    func stopObserving()

    /// 拉取当前播放器最新曲目与进度快照（不得强行唤醒未运行的播放器）
    func fetchSnapshot() async -> MediaSnapshot?

    /// 异步提取当前曲目的专辑封面（建议仅在切歌时调用）
    func fetchArtwork(for trackID: String) async -> Data?

    /// 播放控制指令
    func togglePlayPause() async
    func nextTrack() async
    func previousTrack() async
    func seek(to position: TimeInterval) async
}
