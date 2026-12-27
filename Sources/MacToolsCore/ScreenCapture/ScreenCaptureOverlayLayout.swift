// `ScreenCaptureOverlayLayout` 的截图录屏核心领域实现。
// 负责选择、渲染和会话策略，不直接管理 ScreenCaptureKit 流。

import CoreGraphics

public enum ScreenCaptureEditorToolbarMetrics {
    public static let compactBreakpoint: CGFloat = 848
    public static let ultraCompactBreakpoint: CGFloat = 560
    public static let controlSize: CGFloat = 40
    public static let compactSpacing: CGFloat = 2
    public static let compactPadding: CGFloat = 4

    public static func contentWidth(controlCount: Int) -> CGFloat {
        let count = max(0, controlCount)
        return CGFloat(count) * controlSize
            + CGFloat(max(0, count - 1)) * compactSpacing
            + compactPadding * 2
    }
}

/// 描述 `ScreenCaptureOverlayLayout` 在截图录屏核心领域中可取的状态、选项或错误。
public enum ScreenCaptureOverlayLayout {
    public static let modeToolbarSize = CGSize(width: 196, height: 44)
    public static let editorToolbarSize = CGSize(width: ScreenCaptureEditorToolbarMetrics.compactBreakpoint, height: 68)
    public static let recordingControlSize = CGSize(width: 176, height: 48)

    private static let edgeInset: CGFloat = 12
    private static let topInset: CGFloat = 16
    private static let toolbarGap: CGFloat = 12

    /// 计算并返回 `modeToolbarFrame` 对应的截图录屏核心领域数据或状态结果。
    public static func modeToolbarFrame(displayBounds: CGRect) -> CGRect {
        CGRect(
            x: displayBounds.midX - modeToolbarSize.width / 2,
            y: displayBounds.maxY - topInset - modeToolbarSize.height,
            width: modeToolbarSize.width,
            height: modeToolbarSize.height
        )
    }

    /// 计算并返回 `editorToolbarFrame` 对应的截图录屏核心领域数据或状态结果。
    public static func editorToolbarFrame(
        selectionFrame: CGRect,
        displayBounds: CGRect
    ) -> CGRect {
        let selection = selectionFrame.standardized
        let availableWidth = max(0, displayBounds.width - edgeInset * 2)
        let toolbarSize = CGSize(
            width: min(editorToolbarSize.width, availableWidth),
            height: editorToolbarSize.height
        )
        let minimumX = displayBounds.minX + edgeInset
        let maximumX = displayBounds.maxX - edgeInset - toolbarSize.width
        let preferredX = selection.maxX - toolbarSize.width
        let x = min(max(preferredX, minimumX), maximumX)

        let belowY = selection.minY - toolbarGap - toolbarSize.height
        let aboveY = selection.maxY + toolbarGap
        let preferredY = belowY >= displayBounds.minY + edgeInset ? belowY : aboveY
        let minimumY = displayBounds.minY + edgeInset
        let maximumY = displayBounds.maxY - edgeInset - toolbarSize.height
        let y = min(max(preferredY, minimumY), maximumY)

        return CGRect(origin: CGPoint(x: x, y: y), size: toolbarSize)
    }

    /// 选区包含 Dock 或菜单栏时，按整块屏幕限制缩放，避免“原始大小”被可用区缩小。
    public static func pinBounds(originalSize: CGSize, screen: CGRect, visible: CGRect) -> CGRect {
        originalSize.width > visible.width || originalSize.height > visible.height ? screen : visible
    }

    /// 以鼠标下的图像位置为锚点，保持原比例并把缩放结果限制在当前屏幕内。
    public static func pinnedFrame(
        originalSize: CGSize, current: CGRect, scale: CGFloat, anchor: CGPoint, visibleFrame: CGRect
    ) -> CGRect {
        guard originalSize.width > 0, originalSize.height > 0,
              !current.isEmpty, !visibleFrame.isEmpty else { return current }
        let minimum = min(1, max(0.1, 24 / min(originalSize.width, originalSize.height)))
        let maximum = min(4, visibleFrame.width / originalSize.width, visibleFrame.height / originalSize.height)
        let factor = min(maximum, max(minimum, scale))
        let width = originalSize.width * factor
        let height = originalSize.height * factor
        let x = anchor.x - (anchor.x - current.minX) * width / current.width
        let y = anchor.y - (anchor.y - current.minY) * height / current.height
        return CGRect(
            x: min(max(x, visibleFrame.minX), visibleFrame.maxX - width),
            y: min(max(y, visibleFrame.minY), visibleFrame.maxY - height),
            width: width, height: height
        )
    }

    /// 保存 `recordingControlFrame` 接收的截图录屏核心领域数据，并保持既有持久化约束。
    public static func recordingControlFrame(visibleFrame: CGRect) -> CGRect {
        CGRect(
            x: visibleFrame.midX - recordingControlSize.width / 2,
            y: visibleFrame.maxY - topInset - recordingControlSize.height,
            width: recordingControlSize.width,
            height: recordingControlSize.height
        )
    }
}
