import XCTest
@testable import MacToolsCore

final class TranslationServiceTests: XCTestCase {
    func testBailianProviderWithoutAPIKeyReturnsProviderNotConfigured() async {
        let provider = BailianTranslationProvider(configuration: nil)
        let request = TranslationRequest(
            text: "hello",
            sourceLanguage: nil,
            targetLanguage: "zh"
        )

        let result = await provider.translate(request)

        XCTAssertEqual(result, .failure(.providerNotConfigured))
    }

    func testConfiguredBailianProviderSendsOpenAICompatibleRequest() async throws {
        let httpClient = RecordingTranslationHTTPClient(
            response: .success(Self.bailianResponse(text: "你好"))
        )
        let provider = BailianTranslationProvider(
            configuration: BailianTranslationConfiguration(
                apiKey: "sk-test-key",
                model: "qwen-mt-flash",
                endpointURL: URL(string: "https://example.com/v1/chat/completions")!
            ),
            httpClient: httpClient
        )
        let request = TranslationRequest(
            text: "hello",
            sourceLanguage: "en",
            targetLanguage: "zh"
        )

        let result = await provider.translate(request)

        XCTAssertEqual(result, .success(TranslationResponse(translatedText: "你好", providerID: "bailian")))
        let sentRequest = try XCTUnwrap(httpClient.requests.first)
        XCTAssertEqual(sentRequest.url?.absoluteString, "https://example.com/v1/chat/completions")
        XCTAssertEqual(sentRequest.httpMethod, "POST")
        XCTAssertEqual(sentRequest.value(forHTTPHeaderField: "Authorization"), "Bearer sk-test-key")
        XCTAssertEqual(sentRequest.value(forHTTPHeaderField: "Content-Type"), "application/json")

        let body = try XCTUnwrap(sentRequest.httpBody)
        let json = try JSONSerialization.jsonObject(with: body) as? [String: Any]
        XCTAssertEqual(json?["model"] as? String, "qwen-mt-flash")

        let messages = try XCTUnwrap(json?["messages"] as? [[String: Any]])
        XCTAssertEqual(messages.first?["role"] as? String, "user")
        XCTAssertEqual(messages.first?["content"] as? String, "hello")

        let translationOptions = try XCTUnwrap(json?["translation_options"] as? [String: String])
        XCTAssertEqual(translationOptions["source_lang"], "English")
        XCTAssertEqual(translationOptions["target_lang"], "Chinese")
    }

    func testBailianProviderOmitsSourceLanguageWhenRequestUsesAutoDetection() async throws {
        let httpClient = RecordingTranslationHTTPClient(
            response: .success(Self.bailianResponse(text: "你好"))
        )
        let provider = BailianTranslationProvider(
            configuration: BailianTranslationConfiguration(
                apiKey: "sk-test-key",
                model: "qwen-mt-flash",
                endpointURL: URL(string: "https://example.com/v1/chat/completions")!
            ),
            httpClient: httpClient
        )

        _ = await provider.translate(
            TranslationRequest(text: "hello", sourceLanguage: nil, targetLanguage: "zh")
        )

        let sentRequest = try XCTUnwrap(httpClient.requests.first)
        let body = try XCTUnwrap(sentRequest.httpBody)
        let json = try JSONSerialization.jsonObject(with: body) as? [String: Any]
        let translationOptions = try XCTUnwrap(json?["translation_options"] as? [String: String])
        XCTAssertNil(translationOptions["source_lang"])
        XCTAssertEqual(translationOptions["target_lang"], "Chinese")
    }

    func testBailianProviderMapsProviderErrors() async {
        let httpClient = RecordingTranslationHTTPClient(
            response: .success(
                .init(
                    data: Data(#"{"error":{"message":"invalid api key"}}"#.utf8),
                    statusCode: 401
                )
            )
        )
        let provider = BailianTranslationProvider(
            configuration: BailianTranslationConfiguration(
                apiKey: "sk-test-key",
                model: "qwen-mt-flash",
                endpointURL: URL(string: "https://example.com/v1/chat/completions")!
            ),
            httpClient: httpClient
        )

        let result = await provider.translate(
            TranslationRequest(text: "hello", sourceLanguage: nil, targetLanguage: "zh")
        )

        XCTAssertEqual(result, .failure(.providerFailure("invalid api key")))
    }

    func testTranslateAutomaticallyTargetsChineseForEnglishInput() async {
        let provider = RecordingTranslationProvider(
            response: .success(TranslationResponse(translatedText: "你好", providerID: "test"))
        )
        let service = TranslationService(provider: provider)

        let result = await service.translateAutomatically("hello")

        XCTAssertEqual(
            provider.requests,
            [TranslationRequest(text: "hello", sourceLanguage: nil, targetLanguage: "zh")]
        )
        XCTAssertEqual(result, .success(TranslationResponse(translatedText: "你好", providerID: "test")))
    }

    func testTranslateAutomaticallyTargetsEnglishForChineseInput() async {
        let provider = RecordingTranslationProvider(
            response: .success(TranslationResponse(translatedText: "hello", providerID: "test"))
        )
        let service = TranslationService(provider: provider)

        let result = await service.translateAutomatically("你好")

        XCTAssertEqual(
            provider.requests,
            [TranslationRequest(text: "你好", sourceLanguage: nil, targetLanguage: "en")]
        )
        XCTAssertEqual(result, .success(TranslationResponse(translatedText: "hello", providerID: "test")))
    }

    func testTranslateAutomaticallyTargetsChineseForOtherLanguageInput() async {
        let provider = RecordingTranslationProvider(
            response: .success(TranslationResponse(translatedText: "你好", providerID: "test"))
        )
        let service = TranslationService(provider: provider)

        let result = await service.translateAutomatically("bonjour")

        XCTAssertEqual(
            provider.requests,
            [TranslationRequest(text: "bonjour", sourceLanguage: nil, targetLanguage: "zh")]
        )
        XCTAssertEqual(result, .success(TranslationResponse(translatedText: "你好", providerID: "test")))
    }

    func testCustomChatModelUsesTranslationPromptAndOmitsBailianOptions() async throws {
        let client = RecordingTranslationHTTPClient(response: .success(Self.bailianResponse(text: "你好")))
        let settings = TranslationSettings(
            providerID: TranslationRequestFormat.chatCompletions.rawValue,
            apiKey: "synthetic-placeholder",
            model: "custom-chat-model",
            endpointURLString: "https://example.invalid/v1/chat/completions"
        )
        let provider = BailianTranslationProvider(configuration: settings.bailianConfiguration, httpClient: client)
        let result = await provider.translate(.init(text: "hello", sourceLanguage: nil, targetLanguage: "zh"))
        XCTAssertEqual(result, .success(.init(translatedText: "你好", providerID: "chat-completions")))
        let sent = try XCTUnwrap(client.requests.first)
        XCTAssertEqual(sent.url?.absoluteString, settings.endpointURLString)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(sent.httpBody)) as? [String: Any])
        XCTAssertEqual(json["model"] as? String, "custom-chat-model")
        XCTAssertNil(json["translation_options"])
        let messages = try XCTUnwrap(json["messages"] as? [[String: String]])
        XCTAssertEqual(messages.count, 2)
        XCTAssertEqual(messages[0]["role"], "system")
        XCTAssertTrue(messages[0]["content"]?.contains("to Chinese") == true)
        XCTAssertEqual(messages[1], ["role": "user", "content": "hello"])
    }

    func testCustomChatModelTranslatesWithExplicitSourceAndTarget() async throws {
        let client = RecordingTranslationHTTPClient(response: .success(Self.bailianResponse(text: "hello")))
        let provider = BailianTranslationProvider(configuration: .init(
            apiKey: "synthetic-placeholder", model: "custom-model",
            endpointURL: URL(string: "https://example.invalid/chat/completions")!, requestFormat: .chatCompletions
        ), httpClient: client)
        _ = await provider.translate(.init(text: "你好", sourceLanguage: "zh", targetLanguage: "en"))
        let data = try XCTUnwrap(client.requests.first?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let messages = try XCTUnwrap(json["messages"] as? [[String: String]])
        XCTAssertTrue(messages[0]["content"]?.contains("from Chinese to English") == true)
    }

    func testDeepSeekBaseURLSendsGenericRequestWithoutAliyunHostOrOptions() async throws {
        let client = RecordingTranslationHTTPClient(response: .success(Self.bailianResponse(text: "评审")))
        // 复现旧版固定 providerID，用户只修改地址、模型和密钥的场景。
        let settings = TranslationSettings(apiKey: "synthetic-deepseek-placeholder", model: "deepseek-flash",
            endpointURLString: "https://api.deepseek.com")
        let service = TranslationService(provider: BailianTranslationProvider(configuration: settings.bailianConfiguration, httpClient: client))
        let result = await service.translateAutomatically("Review")
        XCTAssertEqual(result, .success(.init(translatedText: "评审", providerID: "chat-completions")))
        let request = try XCTUnwrap(client.requests.first)
        XCTAssertEqual(request.url?.absoluteString, "https://api.deepseek.com/chat/completions")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer synthetic-deepseek-placeholder")
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? [String: Any])
        XCTAssertEqual(json["model"] as? String, "deepseek-flash")
        XCTAssertNil(json["translation_options"])
        let messages = try XCTUnwrap(json["messages"] as? [[String: String]])
        XCTAssertEqual(messages[0]["role"], "system")
        XCTAssertTrue(messages[0]["content"]?.contains("to Chinese") == true)
        XCTAssertEqual(messages[1], ["role": "user", "content": "Review"])
    }

    private static func bailianResponse(text: String) -> TranslationHTTPResponse {
        TranslationHTTPResponse(
            data: Data(
                """
                {
                  "choices": [
                    {
                      "message": {
                        "role": "assistant",
                        "content": "\(text)"
                      }
                    }
                  ]
                }
                """.utf8
            ),
            statusCode: 200
        )
    }
}

private final class RecordingTranslationProvider: TranslationProvider, @unchecked Sendable {
    let providerID = "test"
    private(set) var requests: [TranslationRequest] = []
    private let response: Result<TranslationResponse, TranslationError>

    init(response: Result<TranslationResponse, TranslationError>) {
        self.response = response
    }

    func translate(_ request: TranslationRequest) async -> Result<TranslationResponse, TranslationError> {
        requests.append(request)
        return response
    }
}

private final class RecordingTranslationHTTPClient: TranslationHTTPClient, @unchecked Sendable {
    private(set) var requests: [URLRequest] = []
    private let response: Result<TranslationHTTPResponse, Error>

    init(response: Result<TranslationHTTPResponse, Error>) {
        self.response = response
    }

    func send(_ request: URLRequest) async throws -> TranslationHTTPResponse {
        requests.append(request)
        return try response.get()
    }
}
