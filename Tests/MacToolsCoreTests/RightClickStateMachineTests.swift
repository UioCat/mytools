import XCTest
@testable import MacToolsCore

final class RightClickStateMachineTests: XCTestCase {
    func testDuplicateDownAfterLongPressCannotReopenSystemMenu() {
        var router = RightClickGestureRouter(thresholdMilliseconds: 250)
        _ = router.handle(.pressed(atMilliseconds: 1_000))
        XCTAssertEqual(router.handle(.timerFired(atMilliseconds: 1_250)), .suppressAndTriggerSuperRightClick)
        _ = router.handle(.pressed(atMilliseconds: 1_260))
        XCTAssertEqual(router.handle(.released(atMilliseconds: 1_300)), .suppressOriginalEvent)
    }

    func testReleaseWithoutCapturedDownPassesThrough() {
        var router = RightClickGestureRouter(thresholdMilliseconds: 250)
        XCTAssertEqual(router.handle(.released(atMilliseconds: 1_000)), .passOriginalEvent)
    }

    func testGestureRouterSuppressesPressAndReplaysSystemClickForShortPress() {
        var router = RightClickGestureRouter(thresholdMilliseconds: 600)

        XCTAssertEqual(router.handle(.pressed(atMilliseconds: 1_000)), .suppressOriginalEvent)
        XCTAssertEqual(router.handle(.released(atMilliseconds: 1_120)), .suppressAndReplaySystemRightClick)
    }

    func testGestureRouterSuppressesReleaseAfterLongPressWithoutReplayingSystemClick() {
        var router = RightClickGestureRouter(thresholdMilliseconds: 600)

        XCTAssertEqual(router.handle(.pressed(atMilliseconds: 1_000)), .suppressOriginalEvent)
        XCTAssertEqual(router.handle(.timerFired(atMilliseconds: 1_600)), .suppressAndTriggerSuperRightClick)
        XCTAssertEqual(router.handle(.released(atMilliseconds: 1_700)), .suppressOriginalEvent)
    }

    func testGestureRouterTriggersLongPressOnReleaseWhenTimerHasNotConsumedThreshold() {
        var router = RightClickGestureRouter(thresholdMilliseconds: 250)

        XCTAssertEqual(router.handle(.pressed(atMilliseconds: 1_000)), .suppressOriginalEvent)
        XCTAssertEqual(router.handle(.timerFired(atMilliseconds: 1_249)), .suppressOriginalEvent)
        XCTAssertEqual(router.handle(.released(atMilliseconds: 1_250)), .suppressAndTriggerSuperRightClick)
    }

    func testShortPressAllowsSystemMenuAndClearsPressState() {
        var machine = RightClickStateMachine(thresholdMilliseconds: 600)

        XCTAssertEqual(machine.handle(.pressed(atMilliseconds: 1_000)), .none)
        XCTAssertEqual(machine.handle(.released(atMilliseconds: 1_200)), .allowSystemMenu)
        XCTAssertEqual(machine.handle(.timerFired(atMilliseconds: 1_600)), .none)
    }

    func testLongPressTriggersSuperRightClickAtThreshold() {
        var machine = RightClickStateMachine(thresholdMilliseconds: 600)

        XCTAssertEqual(machine.handle(.pressed(atMilliseconds: 1_000)), .none)

        XCTAssertEqual(machine.handle(.timerFired(atMilliseconds: 1_599)), .none)
        XCTAssertEqual(machine.handle(.timerFired(atMilliseconds: 1_600)), .triggerSuperRightClick)
    }

    func testReleaseAtThresholdTriggersWhenTimerHasNotFired() {
        var machine = RightClickStateMachine(thresholdMilliseconds: 250)

        XCTAssertEqual(machine.handle(.pressed(atMilliseconds: 1_000)), .none)
        XCTAssertEqual(machine.handle(.released(atMilliseconds: 1_250)), .triggerSuperRightClick)
        XCTAssertEqual(machine.handle(.timerFired(atMilliseconds: 1_300)), .none)
    }

    func testReleaseAfterTriggerClearsPressStateWithoutSystemMenu() {
        var machine = RightClickStateMachine(thresholdMilliseconds: 600)

        XCTAssertEqual(machine.handle(.pressed(atMilliseconds: 1_000)), .none)
        XCTAssertEqual(machine.handle(.timerFired(atMilliseconds: 1_600)), .triggerSuperRightClick)

        XCTAssertEqual(machine.handle(.released(atMilliseconds: 1_700)), .none)
        XCTAssertEqual(machine.handle(.timerFired(atMilliseconds: 2_000)), .none)
    }

    func testRepeatedTimerAfterTriggerReturnsNone() {
        var machine = RightClickStateMachine(thresholdMilliseconds: 600)

        XCTAssertEqual(machine.handle(.pressed(atMilliseconds: 1_000)), .none)
        XCTAssertEqual(machine.handle(.timerFired(atMilliseconds: 1_600)), .triggerSuperRightClick)

        XCTAssertEqual(machine.handle(.timerFired(atMilliseconds: 1_800)), .none)
    }
}

final class SelectionCaptureServiceTests: XCTestCase {
    func testCaptureSelectionUsesAccessibleSelectedTextWithoutCopyShortcut() {
        let pasteboard = FakePasteboardClient(payload: ClipboardPayload(text: "clipboard text"))
        let sender = FakePasteEventSender()
        let reader = FakeSelectedTextReader(selectedText: "selected text")
        let service = SelectionCaptureService(
            pasteboard: pasteboard,
            eventSender: sender,
            selectedTextReader: reader
        )

        let payload = service.captureSelection()

        XCTAssertEqual(payload, ClipboardPayload(text: "selected text"))
        XCTAssertEqual(reader.readCount, 1)
        XCTAssertEqual(sender.sendCopyCount, 0)
        XCTAssertEqual(pasteboard.readCount, 0)
    }

    func testCaptureSelectionSendsCopyShortcutThenReadsPayload() {
        let pasteboard = FakePasteboardClient(payload: ClipboardPayload(text: "selected text"))
        let sender = FakePasteEventSender {
            pasteboard.changeCount += 1
        }
        let reader = FakeSelectedTextReader(selectedText: nil)
        let service = SelectionCaptureService(
            pasteboard: pasteboard,
            eventSender: sender,
            selectedTextReader: reader
        )

        let payload = service.captureSelection()

        XCTAssertEqual(payload, ClipboardPayload(text: "selected text"))
        XCTAssertEqual(reader.readCount, 1)
        XCTAssertEqual(sender.sendCopyCount, 1)
        XCTAssertEqual(sender.sendPasteCount, 0)
        XCTAssertEqual(pasteboard.readCount, 1)
    }

    func testCaptureSelectionFallsBackToCopyForAccessibilityObjectReplacementCharacter() {
        let pasteboard = FakePasteboardClient(payload: ClipboardPayload(text: "Extreme Possible Agent"))
        let sender = FakePasteEventSender {
            pasteboard.changeCount += 1
        }
        let reader = FakeSelectedTextReader(selectedText: "\u{FFFC}")
        let service = SelectionCaptureService(
            pasteboard: pasteboard,
            eventSender: sender,
            selectedTextReader: reader
        )

        let payload = service.captureSelection()

        XCTAssertEqual(payload, ClipboardPayload(text: "Extreme Possible Agent"))
        XCTAssertEqual(reader.readCount, 1)
        XCTAssertEqual(sender.sendCopyCount, 1)
        XCTAssertEqual(pasteboard.readCount, 1)
    }

    func testCaptureSelectionReturnsEmptyPayloadWhenCopyFallbackDoesNotChangePasteboard() {
        let pasteboard = FakePasteboardClient(payload: ClipboardPayload(imageData: Data([1, 2, 3])))
        let sender = FakePasteEventSender()
        let reader = FakeSelectedTextReader(selectedText: nil)
        let service = SelectionCaptureService(
            pasteboard: pasteboard,
            eventSender: sender,
            selectedTextReader: reader
        )

        let payload = service.captureSelection()

        XCTAssertEqual(payload, ClipboardPayload())
        XCTAssertEqual(reader.readCount, 1)
        XCTAssertEqual(sender.sendCopyCount, 1)
        XCTAssertEqual(pasteboard.readCount, 0)
    }
}

private final class FakeSelectedTextReader: SelectedTextReading {
    private(set) var readCount = 0
    private let selectedText: String?

    init(selectedText: String?) {
        self.selectedText = selectedText
    }

    func readSelectedText() -> String? {
        readCount += 1
        return selectedText
    }
}

final class SuperRightClickServiceTests: XCTestCase {
    func testHandleDecisionReturnsNilForNonTriggerWithoutCapturingSelection() async {
        let selectionCapture = FakeSelectionCapture(payload: ClipboardPayload(text: "hello"))
        let translationProvider = RecordingTranslationProvider()
        let service = SuperRightClickService(
            settings: SuperRightClickSettings(isEnabled: true, longPressMilliseconds: 600),
            selectionCapture: selectionCapture,
            classifier: ClipboardClassifier(),
            translationService: TranslationService(provider: translationProvider)
        )

        let result = await service.handleDecision(
            .allowSystemMenu,
            sourceApplication: .notes
        )

        XCTAssertNil(result)
        XCTAssertEqual(selectionCapture.captureCount, 0)
        XCTAssertTrue(translationProvider.requests.isEmpty)
    }

    func testHandleDecisionCapturesTextSelectionAndDefersTranslation() async {
        let selectionCapture = FakeSelectionCapture(payload: ClipboardPayload(text: "hello"))
        let translationProvider = RecordingTranslationProvider()
        let service = SuperRightClickService(
            settings: SuperRightClickSettings(isEnabled: true, longPressMilliseconds: 600),
            selectionCapture: selectionCapture,
            classifier: ClipboardClassifier(),
            translationService: TranslationService(provider: translationProvider)
        )

        let result = await service.handleDecision(
            .triggerSuperRightClick,
            sourceApplication: .notes
        )

        XCTAssertEqual(result?.item.kind, .text)
        XCTAssertEqual(result?.item.text, "hello")
        XCTAssertEqual(result?.item.sourceApp, "Notes")
        XCTAssertEqual(result?.sourceApplication, .notes)
        XCTAssertNil(result?.translation)
        XCTAssertEqual(result?.isTranslationPending, true)
        XCTAssertEqual(selectionCapture.captureCount, 1)
        XCTAssertTrue(translationProvider.requests.isEmpty)

        let translation = await service.translateText("hello")

        XCTAssertEqual(
            translationProvider.requests,
            [TranslationRequest(text: "hello", sourceLanguage: nil, targetLanguage: "zh")]
        )
        XCTAssertEqual(
            translation,
            .success(TranslationResponse(translatedText: "translated", providerID: "test"))
        )
    }

    func testTranslateTextRoutesChineseTextSelectionToEnglishTranslation() async {
        let selectionCapture = FakeSelectionCapture(payload: ClipboardPayload(text: "你好"))
        let translationProvider = RecordingTranslationProvider()
        let service = SuperRightClickService(
            settings: SuperRightClickSettings(isEnabled: true, longPressMilliseconds: 600),
            selectionCapture: selectionCapture,
            classifier: ClipboardClassifier(),
            translationService: TranslationService(provider: translationProvider)
        )

        _ = await service.handleDecision(
            .triggerSuperRightClick,
            sourceApplication: .notes
        )
        XCTAssertTrue(translationProvider.requests.isEmpty)

        _ = await service.translateText("你好")

        XCTAssertEqual(
            translationProvider.requests,
            [TranslationRequest(text: "你好", sourceLanguage: nil, targetLanguage: "en")]
        )
    }

    func testDeepSeekPresetTranslatesSelectedTextWithGenericRequest() async throws {
        let settings = TranslationServicePreset.deepSeek.applying(to: .init(apiKey: "synthetic-deepseek-placeholder"))
        let client = DeepSeekRightClickHTTPClient()
        let service = SuperRightClickService(
            settings: SuperRightClickSettings(isEnabled: true, longPressMilliseconds: 300),
            selectionCapture: FakeSelectionCapture(payload: ClipboardPayload(text: "Review")),
            classifier: ClipboardClassifier(),
            translationService: TranslationService(provider: BailianTranslationProvider(
                configuration: settings.bailianConfiguration, httpClient: client))
        )
        let captured = await service.handleDecision(.triggerSuperRightClick, sourceApplication: .notes)
        XCTAssertEqual(captured?.item.text, "Review")
        let translated = await service.translateText("Review")
        XCTAssertEqual(translated, .success(.init(translatedText: "评审", providerID: "chat-completions")))
        let requests = await client.requests
        let request = try XCTUnwrap(requests.first)
        XCTAssertEqual(request.url?.absoluteString, "https://api.deepseek.com/chat/completions")
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? [String: Any])
        XCTAssertEqual(body["model"] as? String, "deepseek-flash")
        XCTAssertNil(body["translation_options"])
    }

    func testHandleDecisionReturnsNilWhenSuperRightClickIsDisabled() async {
        let selectionCapture = FakeSelectionCapture(payload: ClipboardPayload(text: "hello"))
        let translationProvider = RecordingTranslationProvider()
        let service = SuperRightClickService(
            settings: SuperRightClickSettings(isEnabled: false, longPressMilliseconds: 600),
            selectionCapture: selectionCapture,
            classifier: ClipboardClassifier(),
            translationService: TranslationService(provider: translationProvider)
        )

        let result = await service.handleDecision(
            .triggerSuperRightClick,
            sourceApplication: .notes
        )

        XCTAssertNil(result)
        XCTAssertEqual(selectionCapture.captureCount, 0)
        XCTAssertTrue(translationProvider.requests.isEmpty)
    }
}

final class SuperRightClickPresentationRouterTests: XCTestCase {
    func testEmptySelectionInRegularApplicationShowsWindowLayoutsOnly() {
        XCTAssertEqual(
            SuperRightClickPresentationRouter.route(
                for: .unknown,
                sourceApplication: .notes
            ),
            .windowLayoutOnly
        )
        XCTAssertEqual(
            SuperRightClickPresentationRouter.route(
                for: .imageData,
                sourceApplication: .notes
            ),
            .windowLayoutOnly
        )
    }

    func testEmptySelectionInFinderUsesCurrentFolder() {
        XCTAssertEqual(
            SuperRightClickPresentationRouter.route(
                for: .unknown,
                sourceApplication: .finder
            ),
            .finderCurrentFolder
        )
    }

    func testSelectedTextAndFileSystemItemsKeepTheirContentRoutes() {
        XCTAssertEqual(
            SuperRightClickPresentationRouter.route(
                for: .text,
                sourceApplication: .notes
            ),
            .text
        )
        XCTAssertEqual(
            SuperRightClickPresentationRouter.route(
                for: .url,
                sourceApplication: .notes
            ),
            .text
        )
        XCTAssertEqual(
            SuperRightClickPresentationRouter.route(
                for: .file,
                sourceApplication: .finder
            ),
            .fileSystem
        )
        XCTAssertEqual(
            SuperRightClickPresentationRouter.route(
                for: .folder,
                sourceApplication: .finder
            ),
            .fileSystem
        )
        XCTAssertEqual(
            SuperRightClickPresentationRouter.route(
                for: .imageFile,
                sourceApplication: .finder
            ),
            .fileSystem
        )
    }
}

private final class FakePasteboardClient: PasteboardClient {
    var changeCount = 0
    private(set) var readCount = 0
    private let payload: ClipboardPayload

    init(payload: ClipboardPayload) {
        self.payload = payload
    }

    func readPayload() -> ClipboardPayload {
        readCount += 1
        return payload
    }
}

private final class FakePasteEventSender: PasteEventSender {
    private(set) var sendCopyCount = 0
    private(set) var sendPasteCount = 0
    private let onCopy: () -> Void

    init(onCopy: @escaping () -> Void = {}) {
        self.onCopy = onCopy
    }

    func sendCopyShortcut() {
        sendCopyCount += 1
        onCopy()
    }

    func sendPasteShortcut() {
        sendPasteCount += 1
    }
}

private final class FakeSelectionCapture: SelectionCapturing, @unchecked Sendable {
    private(set) var captureCount = 0
    private let payload: ClipboardPayload

    init(payload: ClipboardPayload) {
        self.payload = payload
    }

    func captureSelection() -> ClipboardPayload {
        captureCount += 1
        return payload
    }
}

private final class RecordingTranslationProvider: TranslationProvider, @unchecked Sendable {
    let providerID = "test"
    private(set) var requests: [TranslationRequest] = []

    func translate(_ request: TranslationRequest) async -> Result<TranslationResponse, TranslationError> {
        requests.append(request)
        return .success(TranslationResponse(translatedText: "translated", providerID: providerID))
    }
}

private extension SuperRightClickSourceApplication {
    static let notes = SuperRightClickSourceApplication(
        localizedName: "Notes",
        bundleIdentifier: "com.apple.Notes",
        processIdentifier: 42
    )

    static let finder = SuperRightClickSourceApplication(
        localizedName: "访达",
        bundleIdentifier: "com.apple.finder",
        processIdentifier: 43
    )
}

private actor DeepSeekRightClickHTTPClient: TranslationHTTPClient {
    var requests: [URLRequest] = []

    func send(_ request: URLRequest) async throws -> TranslationHTTPResponse {
        requests.append(request)
        return .init(data: Data(#"{"choices":[{"message":{"content":"评审"}}]}"#.utf8), statusCode: 200)
    }
}
