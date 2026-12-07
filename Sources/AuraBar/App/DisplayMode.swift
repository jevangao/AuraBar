import Foundation
import CoreGraphics

/// AuraBar 胶囊的显示宿主形态
public enum DisplayMode: String, CaseIterable, Codable, Sendable {
    /// 嵌入系统顶部菜单栏（NSStatusItem），由系统自动协调空间避让
    case menuBar
    /// 无边框悬浮胶囊（NSPanel），支持顶部菜单栏居中吸附或自由拖拽
    case floating

    public var title: String {
        switch self {
        case .menuBar: return "菜单栏模式"
        case .floating: return "悬浮灵动模式"
        }
    }

    public var shortTitle: String {
        switch self {
        case .menuBar: return "菜单栏"
        case .floating: return "悬浮窗"
        }
    }

    public var symbolName: String {
        switch self {
        case .menuBar: return "menubar.rectangle"
        case .floating: return "macwindow.on.rectangle"
        }
    }
}

/// 悬浮模式下的定位策略
public enum FloatingAnchorStyle: String, CaseIterable, Codable, Sendable {
    /// 自动吸附在主屏顶部菜单栏中间空白区域
    case topMenuBarCenter
    /// 用户自由拖拽到屏幕任意位置
    case freePosition

    public var title: String {
        switch self {
        case .topMenuBarCenter: return "顶部居中吸附"
        case .freePosition: return "自由拖拽定位"
        }
    }
}

/// 胶囊宽度预设
public enum CapsuleWidthPreset: String, CaseIterable, Codable, Sendable {
    case compact
    case standard
    case wide

    public var title: String {
        switch self {
        case .compact: return "紧凑"
        case .standard: return "标准"
        case .wide: return "宽屏歌词"
        }
    }

    public var width: CGFloat {
        switch self {
        case .compact: return 210
        case .standard: return 286
        case .wide: return 360
        }
    }
}
