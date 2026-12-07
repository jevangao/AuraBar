import AppKit
import SwiftUI

/// 包裹 SwiftUI 视图的 AppKit 交互宿主视图
/// 精准处理悬停、滚轮调音量、左键单击展开、悬浮拖拽与右键菜单
public final class InteractionHostingView<Content: View>: NSView {
    private let hostingView: NSHostingView<Content>
    private var trackingArea: NSTrackingArea?

    public var isDraggable: Bool = false
    public var onHoverChanged: ((Bool) -> Void)?
    public var onScrollVolume: ((CGFloat, Bool) -> Void)?
    public var onPrimaryClick: (() -> Void)?
    public var onContextMenu: ((NSEvent, NSView) -> Void)?
    public var onWindowDragEnded: ((CGPoint) -> Void)?

    private var dragStartScreenPoint: NSPoint?
    private var dragStartWindowOrigin: NSPoint?
    private var didMoveDuringDrag = false

    public init(rootView: Content) {
        self.hostingView = NSHostingView(rootView: rootView)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor

        hostingView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(hostingView)
        NSLayoutConstraint.activate([
            hostingView.leadingAnchor.constraint(equalTo: leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: trailingAnchor),
            hostingView.topAnchor.constraint(equalTo: topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func updateRootView(_ rootView: Content) {
        hostingView.rootView = rootView
    }

    public override var acceptsFirstResponder: Bool { true }

    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    public override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingArea {
            removeTrackingArea(existing)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
    }

    public override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        onHoverChanged?(true)
    }

    public override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        onHoverChanged?(false)
    }

    public override func scrollWheel(with event: NSEvent) {
        // 统一滚轮/触控板物理方向：向上推一律增大音量，向下拉一律减小音量
        let rawDelta = event.scrollingDeltaY
        let normalizedDelta = event.isDirectionInvertedFromDevice ? -rawDelta : rawDelta
        if abs(normalizedDelta) > 0.01 {
            onScrollVolume?(normalizedDelta, event.hasPreciseScrollingDeltas)
        }
    }

    public override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) {
            onContextMenu?(event, self)
            return
        }
        dragStartScreenPoint = NSEvent.mouseLocation
        dragStartWindowOrigin = window?.frame.origin
        didMoveDuringDrag = false
    }

    public override func mouseDragged(with event: NSEvent) {
        guard isDraggable,
              let startMouse = dragStartScreenPoint,
              let startOrigin = dragStartWindowOrigin,
              let win = window else {
            return
        }
        let currentMouse = NSEvent.mouseLocation
        let dx = currentMouse.x - startMouse.x
        let dy = currentMouse.y - startMouse.y
        if !didMoveDuringDrag && hypot(dx, dy) < 4.0 {
            return
        }
        didMoveDuringDrag = true
        let newOrigin = NSPoint(x: startOrigin.x + dx, y: startOrigin.y + dy)
        win.setFrameOrigin(newOrigin)
    }

    public override func mouseUp(with event: NSEvent) {
        if didMoveDuringDrag, let win = window {
            onWindowDragEnded?(win.frame.origin)
        } else {
            onPrimaryClick?()
        }
        dragStartScreenPoint = nil
        dragStartWindowOrigin = nil
        didMoveDuringDrag = false
    }

    public override func rightMouseDown(with event: NSEvent) {
        onContextMenu?(event, self)
    }
}
