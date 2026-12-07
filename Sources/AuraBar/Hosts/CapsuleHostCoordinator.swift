import AppKit
import SwiftUI

/// 无焦点抢占的悬浮透明面板基类（支持在全屏应用之上稳定展示）
private final class NonActivatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// 双形态胶囊宿主协调器
/// 负责在「菜单栏模式（NSStatusItem）」与「悬浮灵动模式（NSPanel）」之间无缝热切换，
/// 并统一管理点击展开的控制面板与右键上下文菜单。
@MainActor
public final class CapsuleHostCoordinator: NSObject {
    private let state: AppState

    // 方案 A：菜单栏主胶囊宿主
    private var menuBarStatusItem: NSStatusItem?
    private var menuBarInteractionView: InteractionHostingView<CapsuleView>?

    // 方案 B：悬浮模式胶囊窗口 + 可选迷你托盘图标
    private var floatingPanel: NonActivatingPanel?
    private var floatingInteractionView: InteractionHostingView<CapsuleView>?
    private var miniTrayStatusItem: NSStatusItem?

    // 公共展开控制面板
    private var controlPanel: NonActivatingPanel?
    private var globalClickMonitor: Any?
    private var localKeyMonitor: Any?
    private var screenObserver: NSObjectProtocol?

    private let floatingPadding: CGFloat = 14

    public init(state: AppState) {
        self.state = state
        super.init()

        self.state.onLayoutRequirementChanged = { [weak self] in
            self?.applyCurrentHostMode()
        }

        self.screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.repositionFloatingPanelIfNeeded()
            }
        }
    }

    public func start() {
        applyCurrentHostMode()
    }

    public func stop() {
        dismissControlPanel()
        teardownMenuBarHost()
        teardownFloatingHost()
        teardownMiniTrayIcon()
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
            self.screenObserver = nil
        }
    }

    // MARK: - 双模式热切换总控

    public func applyCurrentHostMode() {
        dismissControlPanel()

        switch state.displayMode {
        case .menuBar:
            teardownFloatingHost()
            teardownMiniTrayIcon()
            setupOrUpdateMenuBarHost()

        case .floating:
            teardownMenuBarHost()
            setupOrUpdateFloatingHost()
            if state.keepTrayIconInFloatingMode {
                setupMiniTrayIconIfNeeded()
            } else {
                teardownMiniTrayIcon()
            }
        }
    }

    // MARK: - 方案 A：NSStatusItem 菜单栏宿主

    private func setupOrUpdateMenuBarHost() {
        let width = state.capsuleWidthPreset.width + 8

        if menuBarStatusItem == nil {
            let item = NSStatusBar.system.statusItem(withLength: width)
            item.behavior = .terminationOnRemoval

            if let button = item.button {
                button.title = ""
                button.image = nil
                button.frame = NSRect(x: 0, y: 0, width: width, height: NSStatusBar.system.thickness)

                let capsule = CapsuleView(state: state, isFloatingHost: false)
                let container = InteractionHostingView(rootView: capsule)
                container.isDraggable = false
                container.frame = button.bounds
                container.autoresizingMask = [.width, .height]
                wireInteractions(for: container, anchorProvider: { [weak button] in
                    guard let button, let win = button.window else { return nil }
                    let rectInWindow = button.convert(button.bounds, to: nil)
                    return win.convertToScreen(rectInWindow)
                })

                button.addSubview(container)
                self.menuBarInteractionView = container
            }
            self.menuBarStatusItem = item
        } else {
            menuBarStatusItem?.length = width
            if let button = menuBarStatusItem?.button {
                button.frame = NSRect(x: 0, y: 0, width: width, height: NSStatusBar.system.thickness)
                menuBarInteractionView?.frame = button.bounds
                menuBarInteractionView?.updateRootView(CapsuleView(state: state, isFloatingHost: false))
            }
        }
    }

    private func teardownMenuBarHost() {
        if let item = menuBarStatusItem {
            NSStatusBar.system.removeStatusItem(item)
            menuBarStatusItem = nil
            menuBarInteractionView = nil
        }
    }

    // MARK: - 方案 B：NSPanel 悬浮灵动宿主

    private func setupOrUpdateFloatingHost() {
        let panelWidth = state.capsuleWidthPreset.width + floatingPadding * 2
        let panelHeight: CGFloat = 26 + floatingPadding * 2

        if floatingPanel == nil {
            let panel = NonActivatingPanel(
                contentRect: NSRect(x: 0, y: 0, width: panelWidth, height: panelHeight),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            panel.level = .statusBar
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.hidesOnDeactivate = false
            panel.isMovableByWindowBackground = false
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]

            let capsule = CapsuleView(state: state, isFloatingHost: true)
            let container = InteractionHostingView(rootView: capsule)
            container.isDraggable = true
            wireInteractions(for: container, anchorProvider: { [weak panel] in
                guard let panel else { return nil }
                return panel.frame.insetBy(dx: self.floatingPadding, dy: self.floatingPadding)
            })
            container.onWindowDragEnded = { [weak self] newOrigin in
                self?.state.saveFloatingOrigin(newOrigin)
            }

            panel.contentView = container
            self.floatingPanel = panel
            self.floatingInteractionView = container
            positionFloatingPanel(panel, size: CGSize(width: panelWidth, height: panelHeight))
            panel.orderFrontRegardless()
        } else if let panel = floatingPanel {
            let oldCenterX = panel.frame.midX
            let oldTopY = panel.frame.maxY
            floatingInteractionView?.updateRootView(CapsuleView(state: state, isFloatingHost: true))

            if state.floatingAnchor == .topMenuBarCenter {
                positionFloatingPanel(panel, size: CGSize(width: panelWidth, height: panelHeight))
            } else {
                let newRect = NSRect(
                    x: oldCenterX - panelWidth / 2,
                    y: oldTopY - panelHeight,
                    width: panelWidth,
                    height: panelHeight
                )
                panel.setFrame(newRect, display: true, animate: true)
            }
            panel.orderFrontRegardless()
        }
    }

    private func positionFloatingPanel(_ panel: NSPanel, size: CGSize) {
        let screen = NSScreen.main ?? NSScreen.screens.first
        guard let screen else { return }

        if state.floatingAnchor == .freePosition, let saved = state.savedFloatingOrigin {
            let visible = screen.frame
            let clampedX = min(max(visible.minX - floatingPadding, saved.x), visible.maxX - size.width + floatingPadding)
            let clampedY = min(max(visible.minY - floatingPadding, saved.y), visible.maxY - size.height + floatingPadding)
            panel.setFrame(NSRect(x: clampedX, y: clampedY, width: size.width, height: size.height), display: true)
            return
        }

        // 顶部菜单栏居中吸附：将 26pt 胶囊垂直居中嵌入系统顶部菜单栏空白区
        let menuBarThickness = max(24, screen.frame.maxY - screen.visibleFrame.maxY)
        let capsuleHeight: CGFloat = 26
        let capsuleTopY = screen.frame.maxY - max(2, (menuBarThickness - capsuleHeight) / 2)
        let originX = round(screen.frame.midX - size.width / 2)
        let originY = round(capsuleTopY - capsuleHeight - floatingPadding)

        panel.setFrame(NSRect(x: originX, y: originY, width: size.width, height: size.height), display: true)
    }

    private func repositionFloatingPanelIfNeeded() {
        guard state.displayMode == .floating,
              let panel = floatingPanel else {
            return
        }
        positionFloatingPanel(panel, size: panel.frame.size)
    }

    private func teardownFloatingHost() {
        floatingPanel?.orderOut(nil)
        floatingPanel = nil
        floatingInteractionView = nil
    }

    // MARK: - 悬浮模式下的迷你托盘快捷入口

    private func setupMiniTrayIconIfNeeded() {
        guard miniTrayStatusItem == nil else { return }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let image = NSImage(systemSymbolName: "waveform.circle.fill", accessibilityDescription: "AuraBar")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "AuraBar（左键展开面板，右键快捷切换模式）"
            button.target = self
            button.action = #selector(handleMiniTrayClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        self.miniTrayStatusItem = item
    }

    private func teardownMiniTrayIcon() {
        if let item = miniTrayStatusItem {
            NSStatusBar.system.removeStatusItem(item)
            miniTrayStatusItem = nil
        }
    }

    @objc private func handleMiniTrayClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            presentContextMenu(event: event, in: sender)
        } else {
            guard let win = sender.window else { return }
            let screenRect = win.convertToScreen(sender.convert(sender.bounds, to: nil))
            toggleControlPanel(anchoredTo: screenRect)
        }
    }

    // MARK: - 通用交互事件接线

    private func wireInteractions(
        for view: InteractionHostingView<CapsuleView>,
        anchorProvider: @escaping () -> NSRect?
    ) {
        view.onHoverChanged = { [weak self] hovering in
            self?.state.isHoveringCapsule = hovering
        }
        view.onScrollVolume = { [weak self] deltaY, isPrecise in
            self?.state.handleScrollVolume(deltaY: deltaY, isPreciseTrackpad: isPrecise)
        }
        view.onPrimaryClick = { [weak self] in
            guard let self, let rect = anchorProvider() else { return }
            self.toggleControlPanel(anchoredTo: rect)
        }
        view.onContextMenu = { [weak self] event, sourceView in
            self?.presentContextMenu(event: event, in: sourceView)
        }
    }

    // MARK: - 点击展开的控制面板（NSPanel 液态玻璃浮层）

    private func toggleControlPanel(anchoredTo anchorRect: NSRect) {
        if state.isPanelPresented, controlPanel != nil {
            dismissControlPanel()
        } else {
            showControlPanel(anchoredTo: anchorRect)
        }
    }

    private func showControlPanel(anchoredTo anchorRect: NSRect) {
        dismissControlPanel()

        let rootView = ControlPanelView(
            state: state,
            onDismiss: { [weak self] in self?.dismissControlPanel() },
            onQuit: { NSApp.terminate(nil) }
        )
        let hosting = NSHostingView(rootView: rootView)
        let fittingSize = hosting.fittingSize
        let panelWidth = max(348, fittingSize.width)
        let panelHeight = max(320, fittingSize.height)

        let panel = NonActivatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: panelWidth, height: panelHeight),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .popUpMenu
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.contentView = hosting

        // 根据胶囊位置智能计算弹出坐标（默认在胶囊正下方，接近底边时翻到上方）
        let targetScreen = NSScreen.screens.first(where: { $0.frame.intersects(anchorRect) })
            ?? NSScreen.main
            ?? NSScreen.screens.first
        let screenFrame = targetScreen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        var originX = anchorRect.midX - panelWidth / 2
        originX = min(max(screenFrame.minX + 10, originX), screenFrame.maxX - panelWidth - 10)

        var originY = anchorRect.minY - panelHeight - 8
        if originY < screenFrame.minY + 10 {
            originY = anchorRect.maxY + 8
        }

        panel.setFrame(NSRect(x: round(originX), y: round(originY), width: panelWidth, height: panelHeight), display: true)
        panel.alphaValue = 0
        panel.orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }

        self.controlPanel = panel
        self.state.isPanelPresented = true
        installDismissMonitors()
    }

    public func dismissControlPanel() {
        removeDismissMonitors()
        if let panel = controlPanel {
            panel.orderOut(nil)
            controlPanel = nil
        }
        state.isPanelPresented = false
    }

    private func installDismissMonitors() {
        removeDismissMonitors()
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, let panel = self.controlPanel else { return }
                let mouseLoc = NSEvent.mouseLocation
                if !panel.frame.contains(mouseLoc) {
                    self.dismissControlPanel()
                }
            }
        }
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 { // ESC
                Task { @MainActor [weak self] in
                    self?.dismissControlPanel()
                }
                return nil
            }
            return event
        }
    }

    private func removeDismissMonitors() {
        if let globalClickMonitor {
            NSEvent.removeMonitor(globalClickMonitor)
            self.globalClickMonitor = nil
        }
        if let localKeyMonitor {
            NSEvent.removeMonitor(localKeyMonitor)
            self.localKeyMonitor = nil
        }
    }

    // MARK: - 原生右键上下文菜单

    private func presentContextMenu(event: NSEvent, in view: NSView) {
        let menu = NSMenu(title: "AuraBar")

        // 1. 双模式切换
        let switchTitle = state.displayMode == .floating ? "嵌入顶部菜单栏" : "切换为悬浮灵动模式"
        let switchItem = NSMenuItem(title: switchTitle, action: #selector(menuToggleDisplayMode), keyEquivalent: "")
        switchItem.target = self
        menu.addItem(switchItem)

        if state.displayMode == .floating {
            let snapItem = NSMenuItem(title: "居中吸附回顶部菜单栏", action: #selector(menuSnapToTopCenter), keyEquivalent: "")
            snapItem.target = self
            snapItem.isEnabled = (state.floatingAnchor != .topMenuBarCenter)
            menu.addItem(snapItem)

            let trayItem = NSMenuItem(title: "悬浮时保留状态栏小图标", action: #selector(menuToggleTrayIcon), keyEquivalent: "")
            trayItem.target = self
            trayItem.state = state.keepTrayIconInFloatingMode ? .on : .off
            menu.addItem(trayItem)
        }

        menu.addItem(.separator())

        // 2. 快捷播控
        let isPlaying = state.mediaAggregator.currentSnapshot?.state == .playing
        let playItem = NSMenuItem(title: isPlaying ? "暂停播放" : "继续播放", action: #selector(menuTogglePlayPause), keyEquivalent: "")
        playItem.target = self
        menu.addItem(playItem)

        let nextItem = NSMenuItem(title: "下一曲", action: #selector(menuNextTrack), keyEquivalent: "")
        nextItem.target = self
        menu.addItem(nextItem)

        let prevItem = NSMenuItem(title: "上一曲", action: #selector(menuPrevTrack), keyEquivalent: "")
        prevItem.target = self
        menu.addItem(prevItem)

        menu.addItem(.separator())

        // 3. 胶囊宽度子菜单
        let widthSubmenu = NSMenu(title: "胶囊宽度")
        for preset in CapsuleWidthPreset.allCases {
            let item = NSMenuItem(title: preset.title, action: #selector(menuSelectWidth(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = preset.rawValue
            item.state = (state.capsuleWidthPreset == preset) ? .on : .off
            widthSubmenu.addItem(item)
        }
        let widthMenuItem = NSMenuItem(title: "胶囊宽度", action: nil, keyEquivalent: "")
        widthMenuItem.submenu = widthSubmenu
        menu.addItem(widthMenuItem)

        let lyricToggle = NSMenuItem(title: "在胶囊中显示实时歌词", action: #selector(menuToggleLyrics), keyEquivalent: "")
        lyricToggle.target = self
        lyricToggle.state = state.showLyricsInCapsule ? .on : .off
        menu.addItem(lyricToggle)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出 AuraBar", action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        NSMenu.popUpContextMenu(menu, with: event, for: view)
    }

    @objc private func menuToggleDisplayMode() {
        state.toggleDisplayMode()
    }

    @objc private func menuSnapToTopCenter() {
        state.snapFloatingToMenuBarCenter()
    }

    @objc private func menuToggleTrayIcon() {
        state.keepTrayIconInFloatingMode.toggle()
    }

    @objc private func menuTogglePlayPause() {
        state.mediaAggregator.togglePlayPause()
    }

    @objc private func menuNextTrack() {
        state.mediaAggregator.nextTrack()
    }

    @objc private func menuPrevTrack() {
        state.mediaAggregator.previousTrack()
    }

    @objc private func menuSelectWidth(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String,
           let preset = CapsuleWidthPreset(rawValue: raw) {
            state.capsuleWidthPreset = preset
        }
    }

    @objc private func menuToggleLyrics() {
        state.showLyricsInCapsule.toggle()
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }
}
