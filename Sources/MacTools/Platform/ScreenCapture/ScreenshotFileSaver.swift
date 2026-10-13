import AppKit
import Foundation
import UniformTypeIdentifiers

/// 系统保存对话框只选择目标，PNG 原子写入在后台执行。
@MainActor
final class ScreenshotFileSaver {
    private let chooseDestination: (NSWindow) async -> URL?

    init(chooseDestination: ((NSWindow) async -> URL?)? = nil) {
        self.chooseDestination = chooseDestination ?? Self.chooseDestination
    }

    func save(_ data: Data, for window: NSWindow) async throws -> Bool {
        guard let destination = await chooseDestination(window) else {
            return false
        }
        try Task.checkCancellation()
        try await Task.detached(priority: .userInitiated) {
            try data.write(to: destination, options: .atomic)
        }.value
        return true
    }

    private static func chooseDestination(for window: NSWindow) async -> URL? {
        let panel = NSSavePanel()
        panel.title = "保存截图"
        panel.allowedContentTypes = [.png]
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH-mm-ss"
        panel.nameFieldStringValue = "MacTools Screenshot \(formatter.string(from: Date())).png"
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                panel.beginSheetModal(for: window) { response in
                    continuation.resume(returning: response == .OK ? panel.url : nil)
                }
            }
        } onCancel: {
            Task { @MainActor in panel.cancel(nil) }
        }
    }
}
