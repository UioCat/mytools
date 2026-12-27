import AppKit
import MacToolsCore

/// 每张贴图只持有选区的合成位图，独立于下一次截图会话。
@MainActor
final class PinnedScreenshotController: NSObject, NSWindowDelegate {
    private(set) var panels: Set<NSPanel> = []

    func show(_ image: CGImage, frame: CGRect) {
        let panel = PinnedScreenshotPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        let view = PinnedScreenshotView(frame: CGRect(origin: .zero, size: frame.size))
        view.image = NSImage(cgImage: image, size: frame.size)
        view.imageScaling = .scaleProportionallyUpOrDown
        view.toolTip = "拖动移动 · 滚轮缩放 · 双击关闭"
        view.setAccessibilityLabel("桌面贴图")
        panel.contentView = view
        panels.insert(panel)
        panel.orderFrontRegardless()
    }

    func windowWillClose(_ notification: Notification) {
        guard let panel = notification.object as? NSPanel else { return }
        panels.remove(panel)
    }
}

private final class PinnedScreenshotPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { close() }
}

private final class PinnedScreenshotView: NSImageView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            window?.close()
        } else {
            window?.performDrag(with: event)
        }
    }

    override func scrollWheel(with event: NSEvent) {
        guard let window, let image, event.scrollingDeltaY != 0 else { return }
        let delta = event.scrollingDeltaY * (event.hasPreciseScrollingDeltas ? 0.008 : 0.1)
        zoom(to: window.frame.width / image.size.width * exp(max(-0.4, min(0.4, delta))),
             around: window.convertPoint(toScreen: event.locationInWindow))
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        let fits = image.flatMap { image in
            window?.screen.map { image.size.width <= $0.frame.width && image.size.height <= $0.frame.height }
        } ?? true
        menu.addItem(withTitle: fits ? "恢复原始大小" : "适应屏幕", action: #selector(restoreSize), keyEquivalent: "").target = self
        menu.addItem(withTitle: "关闭贴图", action: #selector(closePin), keyEquivalent: "").target = self
        return menu
    }

    @objc private func closePin() { window?.close() }

    @objc private func restoreSize() {
        guard let frame = window?.frame else { return }
        zoom(to: 1, around: CGPoint(x: frame.midX, y: frame.midY))
    }

    private func zoom(to scale: CGFloat, around point: CGPoint) {
        guard let window, let image, let screen = window.screen else { return }
        let frame = ScreenCaptureOverlayLayout.pinnedFrame(
            originalSize: image.size, current: window.frame, scale: scale,
            anchor: point, visibleFrame: ScreenCaptureOverlayLayout.pinBounds(
                originalSize: image.size, screen: screen.frame, visible: screen.visibleFrame
            )
        )
        window.setFrame(frame, display: true)
    }
}
