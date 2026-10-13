import AppKit
import ImageIO
import XCTest
import MacToolsCore
@testable import MacTools

final class ScreenshotFileSaverTests: XCTestCase {
    @MainActor
    func testSavesAnnotatedPNGAndReplacesExistingFile() async throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let destination = directory.appendingPathComponent("screenshot.png")
        try Data("old file".utf8).write(to: destination)
        let context = try XCTUnwrap(CGContext(
            data: nil, width: 64, height: 48, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 64, height: 48))
        let image = try XCTUnwrap(context.makeImage())
        let png = try ScreenshotRenderer.pngData(image: image, annotations: [
            .rectangle(CGRect(x: 8, y: 8, width: 32, height: 24), color: .red, lineWidth: 3)
        ])
        let saver = ScreenshotFileSaver(chooseDestination: { _ in destination })

        let saved = try await saver.save(png, for: makeWindow())
        XCTAssertTrue(saved)
        let actual = try Data(contentsOf: destination)
        XCTAssertEqual(actual, png)
        XCTAssertNotEqual(actual, try ScreenshotRenderer.pngData(image: image, annotations: []))
        let source = try XCTUnwrap(CGImageSourceCreateWithData(actual as CFData, nil))
        let decoded = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))
        XCTAssertEqual(decoded.width, 64)
        XCTAssertEqual(decoded.height, 48)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), ["screenshot.png"])
    }

    @MainActor
    func testCancellingDestinationDoesNotWriteAFile() async throws {
        let saver = ScreenshotFileSaver(chooseDestination: { _ in nil })
        let saved = try await saver.save(Data([1]), for: makeWindow())
        XCTAssertFalse(saved)
    }

    @MainActor
    func testWriteFailureCanRetryAtAnotherDestination() async throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        var destination = directory.appendingPathComponent("missing/screenshot.png")
        let saver = ScreenshotFileSaver(chooseDestination: { _ in destination })
        let window = makeWindow()
        do {
            _ = try await saver.save(Data([1, 2]), for: window)
            XCTFail("Saving into a missing directory must fail")
        } catch {
            XCTAssertFalse(FileManager.default.fileExists(atPath: destination.path))
        }
        destination = directory.appendingPathComponent("retry.png")
        let saved = try await saver.save(Data([1, 2]), for: window)
        XCTAssertTrue(saved)
        XCTAssertEqual(try Data(contentsOf: destination), Data([1, 2]))
    }

    @MainActor
    func testCancelledTaskDoesNotWriteLateChosenDestination() async throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let destination = directory.appendingPathComponent("cancelled.png")
        var continuation: CheckedContinuation<URL?, Never>?
        let saver = ScreenshotFileSaver(chooseDestination: { _ in
            await withCheckedContinuation { continuation = $0 }
        })
        let window = makeWindow()
        let task = Task { try await saver.save(Data([1]), for: window) }
        for _ in 0..<1_000 {
            if continuation != nil { break }
            await Task.yield()
        }
        let selection = try XCTUnwrap(continuation)
        task.cancel()
        selection.resume(returning: destination)
        do {
            _ = try await task.value
            XCTFail("Cancelled save must not write")
        } catch is CancellationError {
            XCTAssertFalse(FileManager.default.fileExists(atPath: destination.path))
        }
    }

    private func makeDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    @MainActor
    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        return window
    }
}
