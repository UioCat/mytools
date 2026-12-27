import XCTest
@testable import MacToolsCore

final class TranslationConnectionSettingsTests: XCTestCase {
    func testLegacyCustomModelUsesGenericFormatAndKeepsConnection() throws {
        let data = Data(#"{"model":"custom-mt-model","endpointURLString":"https://example.invalid/translate"}"#.utf8)
        let settings = try JSONDecoder().decode(TranslationSettings.self, from: data)
        XCTAssertEqual(settings.requestFormat, .chatCompletions)
        XCTAssertEqual(settings.model, "custom-mt-model")
        XCTAssertEqual(settings.endpointURLString, "https://example.invalid/translate")
        let defaults = try JSONDecoder().decode(TranslationSettings.self, from: Data("{}".utf8))
        XCTAssertEqual(defaults, TranslationSettings())
    }

    func testCustomFormatRoundTripsWithoutPlaintextCredential() throws {
        let settings = TranslationSettings(providerID: "chat-completions", apiKey: "synthetic-placeholder",
            model: "custom-model", endpointURLString: "https://example.invalid/v1/chat/completions")
        let data = try JSONEncoder().encode(settings)
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains("synthetic-placeholder"))
        let decoded = try JSONDecoder().decode(TranslationSettings.self, from: data)
        XCTAssertEqual(decoded.requestFormat, .chatCompletions)
        XCTAssertEqual(decoded.model, settings.model)
        XCTAssertEqual(decoded.endpointURLString, settings.endpointURLString)
        XCTAssertEqual(decoded.apiKey, "")
    }

    func testInvalidConnectionDoesNotProduceRuntimeConfiguration() {
        let invalid = ["", "relative/path", "file:///tmp/model", "https://", "http://example.invalid/v1",
            "https://user:password@example.invalid/v1", "https://example.invalid/#fragment", "https://example.invalid/a b"]
        for endpoint in invalid {
            let settings = TranslationSettings(apiKey: "synthetic-placeholder", endpointURLString: endpoint)
            XCTAssertNotNil(settings.validationMessage, endpoint)
            XCTAssertFalse(settings.isConfigured, endpoint)
            XCTAssertNil(settings.bailianConfiguration, endpoint)
        }
        let blankModel = TranslationSettings(apiKey: "synthetic-placeholder", model: " \n ")
        XCTAssertEqual(blankModel.validationMessage, "请填写模型名称")
        XCTAssertNil(blankModel.bailianConfiguration)
    }

    func testHTTPSAndLoopbackHTTPAreSupportedAndTrimmed() {
        for endpoint in ["https://example.invalid/v1/chat/completions", "http://localhost:8080/v1/chat/completions",
                         "http://127.0.0.1:8080/v1/chat/completions", "http://[::1]:8080/v1/chat/completions"] {
            let settings = TranslationSettings(apiKey: " synthetic-placeholder ", model: " custom-model ",
                endpointURLString: " \(endpoint) \n")
            XCTAssertNil(settings.validationMessage, endpoint)
            XCTAssertEqual(settings.bailianConfiguration?.endpointURL.absoluteString, endpoint)
            XCTAssertEqual(settings.bailianConfiguration?.model, "custom-model")
        }
    }
    func testSwitchingSchemeRequiresExplicitCredentialEditEvenDuringLoad() {
        let current = TranslationSettings(endpointURLString: "https://localhost:8000")
        let draft = TranslationSettings(endpointURLString: "http://localhost:8000/v1")
        XCTAssertNotNil(draft.saveValidationMessage(replacing: current, apiKeyWasEdited: false))
        XCTAssertNil(draft.saveValidationMessage(replacing: current, apiKeyWasEdited: true))
    }

    func testBaseURLNormalizationAndExistingCustomPaths() {
        let cases = [
            ("https://api.deepseek.com", "https://api.deepseek.com/chat/completions"),
            ("https://api.deepseek.com/", "https://api.deepseek.com/chat/completions"),
            ("https://api.deepseek.com/v1", "https://api.deepseek.com/v1/chat/completions"),
            ("https://api.deepseek.com/v1/", "https://api.deepseek.com/v1/chat/completions"),
            ("https://example.invalid/compatible-mode/v1", "https://example.invalid/compatible-mode/v1/chat/completions"),
            ("https://example.invalid/v1/chat/completions", "https://example.invalid/v1/chat/completions"),
            ("https://example.invalid/custom-translation", "https://example.invalid/custom-translation")
        ]
        for (input, expected) in cases {
            let settings = TranslationSettings(apiKey: "synthetic-placeholder", model: "custom-chat-model", endpointURLString: input)
            XCTAssertEqual(settings.requestEndpointURL?.absoluteString, expected)
            XCTAssertEqual(settings.bailianConfiguration?.endpointURL.absoluteString, expected)
        }
    }

    func testLegacyBailianProviderIDDoesNotForceDeepSeekIntoTranslationProtocol() throws {
        let data = Data(#"{"providerID":"bailian","model":"deepseek-flash","endpointURLString":"https://api.deepseek.com"}"#.utf8)
        let settings = try JSONDecoder().decode(TranslationSettings.self, from: data)
        XCTAssertEqual(settings.requestFormat, .chatCompletions)
        XCTAssertEqual(settings.requestEndpointURL?.host, "api.deepseek.com")
        XCTAssertEqual(TranslationServicePreset(settings: settings), .deepSeek)
        XCTAssertEqual(TranslationSettings().requestFormat, .bailian)
        XCTAssertEqual(TranslationSettings(model: "qwen-mt-plus").requestFormat, .bailian)
    }

    func testServicePresetsPopulateEditableDraftWithoutChangingKeyOrSavedSettings() {
        let original = TranslationSettings(apiKey: "synthetic-placeholder")
        let deepSeek = TranslationServicePreset.deepSeek.applying(to: original)
        XCTAssertEqual(deepSeek.model, "deepseek-flash")
        XCTAssertEqual(deepSeek.requestEndpointURL?.absoluteString, "https://api.deepseek.com/chat/completions")
        XCTAssertEqual(deepSeek.requestFormat, .chatCompletions)
        XCTAssertEqual(deepSeek.apiKey, original.apiKey)
        XCTAssertEqual(original.endpointURLString, TranslationSettings.defaultEndpointURLString)
        var edited = deepSeek
        edited.model = "gateway-model-alias"
        edited.endpointURLString = "https://example.invalid/v1"
        XCTAssertEqual(TranslationServicePreset.custom.applying(to: edited), edited)
        XCTAssertEqual(TranslationServicePreset(settings: edited), .custom)
        let defaults = TranslationServicePreset.bailian.applying(to: edited)
        XCTAssertEqual(defaults.model, TranslationSettings.defaultModel)
        XCTAssertEqual(defaults.requestFormat, .bailian)
    }

}
