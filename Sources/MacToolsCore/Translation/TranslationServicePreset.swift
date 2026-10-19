import Foundation

/// 预设仅填写连接草稿，模型和地址始终可编辑；凭据仍由既有加密存储管理。
public enum TranslationServicePreset: String, CaseIterable, Sendable {
    case bailian
    case deepSeek
    case custom

    public var title: String {
        switch self {
        case .bailian: return "阿里云百炼"
        case .deepSeek: return "DeepSeek"
        case .custom: return "自定义兼容服务"
        }
    }

    public init(settings: TranslationSettings) {
        switch settings.requestEndpointURL?.host?.lowercased() {
        case "api.deepseek.com": self = .deepSeek
        case "dashscope.aliyuncs.com" where settings.requestFormat == .bailian: self = .bailian
        default: self = .custom
        }
    }

    public func applying(to settings: TranslationSettings) -> TranslationSettings {
        var draft = settings
        switch self {
        case .bailian:
            draft.model = TranslationSettings.defaultModel
            draft.endpointURLString = TranslationSettings.defaultEndpointURLString
        case .deepSeek:
            draft.model = "deepseek-flash"
            draft.endpointURLString = "https://api.deepseek.com"
        case .custom:
            return draft
        }
        draft.providerID = draft.requestFormat.rawValue
        return draft
    }
}
