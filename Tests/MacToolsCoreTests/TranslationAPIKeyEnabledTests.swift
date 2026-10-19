import AppKit
import XCTest
@testable import MacToolsCore

final class TranslationAPIKeyEnabledTests: XCTestCase {
    @MainActor
    func testDisabledNativeInputRejectsCommandsAndLateTextChanges() throws {
        for secure in [false, true] {
            let view = TranslationAPIKeyNativeInputView()
            var edits: [String] = []
            var pasteCallbacks = 0
            view.configure(text: "synthetic-original", isSecure: secure, placeholder: "API Key",
                onTextChange: { edits.append($0) }, onCopy: { _ in }, onPaste: { _ in pasteCallbacks += 1 })
            let field = try XCTUnwrap(view.subviews.compactMap { $0 as? NSTextField }.first)
            view.controlTextDidBeginEditing(Notification(name: NSControl.textDidBeginEditingNotification, object: field))
            view.configure(text: "synthetic-original", isSecure: secure, isEnabled: false, placeholder: "API Key",
                onTextChange: { edits.append($0) }, onCopy: { _ in }, onPaste: { _ in pasteCallbacks += 1 })
            XCTAssertFalse(field.isEnabled)
            XCTAssertFalse(field.isEditable)
            XCTAssertFalse(field.isSelectable)
            let event = try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero,
                modifierFlags: .command, timestamp: 0, windowNumber: 0, context: nil,
                characters: "v", charactersIgnoringModifiers: "v", isARepeat: false, keyCode: 9))
            let handler = try XCTUnwrap(field as? TranslationAPIKeyCommandHandlingField)
            // 禁用路径必须在读取系统剪贴板之前返回；此测试无需改动真实剪贴板。
            XCTAssertEqual(handler.onCommandKeyEquivalent?(event), false)
            field.stringValue = "synthetic-late-notification"
            view.controlTextDidChange(Notification(name: NSControl.textDidChangeNotification, object: field))
            XCTAssertTrue(edits.isEmpty)
            XCTAssertEqual(pasteCallbacks, 0)

            view.configure(text: "synthetic-original", isSecure: secure, isEnabled: true, placeholder: "API Key",
                onTextChange: { edits.append($0) }, onCopy: { _ in }, onPaste: { _ in pasteCallbacks += 1 })
            XCTAssertTrue(field.isEnabled)
            XCTAssertTrue(field.isEditable)
            field.stringValue = "synthetic-new"
            view.controlTextDidChange(Notification(name: NSControl.textDidChangeNotification, object: field))
            XCTAssertEqual(edits, ["synthetic-new"])
        }
    }
}
