import XCTest
@testable import MacToolsCore

final class TranslationConnectionSettingsTests: XCTestCase {
    func testLegacySettingsKeepBailianFormatAndCustomConnection() throws {
        let data = Data(#"{"model":"custom-mt-model","endpointURLString":"https://example.invalid/translate"}"#.utf8)
        let settings = try JSONDecoder().decode(TranslationSettings.self, from: data)
        XCTAssertEqual(settings.requestFormat, .bailian)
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
}
