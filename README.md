# AuraBar

面向 **macOS** 的原生菜单栏 / 悬浮灵动音乐胶囊应用（灵感来自 [Yourkaikai/Melos](https://github.com/Yourkaikai/Melos)），使用 **Swift + AppKit + SwiftUI + CoreAudio** 原生打造，发布包仅 `1.5 MB`。

![AuraBar 主视觉](assets/marketing/01_hero_banner.png)

## 核心特性

- **双形态无缝切换**：支持原生嵌入顶部菜单栏（`NSStatusItem`，自动空间避让）与桌面自由悬浮（`NSPanel`，支持自由拖拽与全屏置顶）一键切换。
- **悬停滚轮光学水波调音**：鼠标悬停在胶囊上滚动滚轮或触控板即可通过 **CoreAudio** 直接调节系统音量（无需辅助功能权限），伴随双层光学水波与波峰高光物理反馈。
- **一键切换音频输出设备**：点击胶囊展开液态玻璃控制面板，实时识别扬声器、AirPods、蓝牙耳机、显示器等 CoreAudio 输出设备并一键切换。
- **Apple Music 深度桥接（可扩展多播放器架构）**：通过系统分布式通知 `com.apple.Music.playerInfo` 毫秒级响应切歌与播控，仅在 Music 运行时通信、绝不意外唤醒；支持本地封面提取 + iTunes Search API 封面兜底，并自动提取专辑主色调驱动水波与歌词高光。
- **逐字 / 双语实时歌词引擎**：接入开源 LRCLIB 同步歌词源并带本地磁盘缓存，支持标准 LRC、增强逐字 LRC、同时间戳双语翻译合并以及单曲 `±0.2s` 时间偏移独立微调。

## 界面预览

| 双形态切换（菜单栏 × 桌面悬浮） | 光学水波物理调音 |
| :---: | :---: |
| ![双形态切换](assets/marketing/02_dual_mode_switch.png) | ![光学水波调音](assets/marketing/03_optical_waterwave_volume.png) |

| 全能液态控制面板（双语歌词与音频设备切换） | Windows 11 任务栏概念预览（后续规划） |
| :---: | :---: |
| ![全能控制面板](assets/marketing/04_control_panel_showcase.png) | ![Windows 11 任务栏预览](assets/marketing/win11_taskbar_showcase.png) |

## 快速构建与运行

环境要求：**macOS 14.0+**、**Swift 6.0+ / Xcode**。

```bash
# 运行单元测试
swift test

# 打包为标准 macOS 应用包 build/AuraBar.app
chmod +x scripts/build-app.sh
./scripts/build-app.sh release

# 启动应用
open build/AuraBar.app
```

> 首次与 Apple Music 通信时，macOS 会弹出自动化权限提示，点击「允许」即可实时同步曲目、封面、歌词并提供播控。

## 项目结构

```text
AuraBar/
├── Package.swift
├── scripts/
│   ├── build-app.sh                     # 编译并组装签名 AuraBar.app
│   └── render-marketing.swift           # 原生 SwiftUI 宣传图渲染脚本
├── assets/marketing/                    # 宣传图高清无损 PNG 素材
├── Sources/AuraBar/
│   ├── App/                             # 应用入口、全局状态、显示模式配置
│   ├── Core/
│   │   ├── Audio/                       # CoreAudio 音量读写与输出设备切换
│   │   ├── Media/                       # 可扩展 MediaSourceProvider 协议 + Apple Music 桥接
│   │   └── Lyrics/                      # LRC 逐字/双语解析器 + LRCLIB 歌词引擎与缓存
│   ├── Hosts/                           # NSStatusItem / NSPanel 双宿主协调器与交互层
│   └── UI/                              # 液态胶囊、光学水波画布与展开控制面板
└── Tests/AuraBarTests/                  # LRC 歌词解析与时间轴单元测试
```

## 后续迭代规划

- [ ] 接入更多主流音乐播放器：Spotify、网易云音乐、QQ 音乐、浏览器网页版媒体
- [ ] 扩展多歌词源：网易云 YRC 逐字歌词、QQ 音乐 QRC、本地 `.lrc` 读取
- [ ] 顶部菜单栏空白区智能居中吸附与自动避让
- [ ] 全屏专注模式（Metal 着色器动态背景 + 大字歌词排版）
- [ ] Windows 11 48px 底部任务栏左侧常驻版本
