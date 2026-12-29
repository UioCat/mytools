import AppKit
import MacToolsCore

/// 每张贴图只持有选区的合成位图，独立于下一次截图会话。
@MainActor
final class PinnedScreenshotController: NSObject, NSWindowDelegate {
    private(set) var panels: Set<NSPanel> = []

    func show(_ image: CGImage, frame: CGRect) {
        let panel = PinnedScreenshotPanel(
            contentRect: PinnedScreenshotView.panelFrame(for: frame),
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
        let view = PinnedScreenshotView(image: NSImage(cgImage: image, size: frame.size))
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

private final class PinnedScreenshotView: NSView {
    private static let border: CGFloat = 2
    private let image: NSImage
    private var imageRect: CGRect { bounds.insetBy(dx: Self.border, dy: Self.border) }

    // 只扩展窗口，选区位置、原图像素和滚轮锚点均按图像自身的矩形计算。
    static func panelFrame(for imageFrame: CGRect) -> CGRect {
        imageFrame.insetBy(dx: -border, dy: -border)
    }

    init(image: NSImage) {
        self.image = image
        super.init(frame: Self.panelFrame(for: CGRect(origin: .zero, size: image.size)))
        setAccessibilityElement(true)
        setAccessibilityRole(.image)
    }

    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        // 外深内浅的两道细边在同色背景上也能分辨，不写入截图内容。
        NSColor.black.withAlphaComponent(0.55).set()
        bounds.frame(withWidth: 1, using: .copy)
        NSColor.white.withAlphaComponent(0.85).set()
        bounds.insetBy(dx: 1, dy: 1).frame(withWidth: 1, using: .copy)
        image.draw(in: imageRect, from: .zero, operation: .copy, fraction: 1,
                   respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high.rawValue])
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            window?.close()
        } else {
            window?.performDrag(with: event)
        }
    }

    override func scrollWheel(with event: NSEvent) {
        guard let window, event.scrollingDeltaY != 0 else { return }
        let delta = event.scrollingDeltaY * (event.hasPreciseScrollingDeltas ? 0.008 : 0.1)
        let scale = imageRect.width / image.size.width
        zoom(to: scale * exp(max(-0.4, min(0.4, delta))),
             around: window.convertPoint(toScreen: event.locationInWindow))
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        let fits = window?.screen.map {
            image.size.width <= $0.frame.width && image.size.height <= $0.frame.height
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
        guard let window, let screen = window.screen else { return }
        let current = window.frame.insetBy(dx: Self.border, dy: Self.border)
        let frame = ScreenCaptureOverlayLayout.pinnedFrame(
            originalSize: image.size, current: current, scale: scale,
            anchor: point, visibleFrame: ScreenCaptureOverlayLayout.pinBounds(
                originalSize: image.size, screen: screen.frame, visible: screen.visibleFrame
            )
        )
        window.setFrame(Self.panelFrame(for: frame), display: true)
    }
}
