import Foundation

public nonisolated struct LinkPreviewState: Codable, Hashable, Sendable {
    public enum Status: String, Codable, Sendable {
        case idle
        case fetching
        case fetchingImage = "fetching_image"
        case ready
        case failed
    }

    public var chatId: Int
    public var url: String?
    public var status: Status
    public var preview: LinkPreview?
    public var error: String?

    public enum CodingKeys: String, CodingKey {
        case chatId = "chat_id"
        case url
        case status
        case preview
        case error
    }

    public init(
        chatId: Int,
        url: String? = nil,
        status: Status,
        preview: LinkPreview? = nil,
        error: String? = nil
    ) {
        self.chatId = chatId
        self.url = url
        self.status = status
        self.preview = preview
        self.error = error
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        chatId = try container.decodeIfPresent(Int.self, forKey: .chatId) ?? 0
        url = try container.decodeIfPresent(String.self, forKey: .url)
        let rawStatus = try container.decodeIfPresent(String.self, forKey: .status) ?? Status.idle.rawValue
        status = Status(rawValue: rawStatus) ?? .failed
        preview = try? container.decodeIfPresent(LinkPreview.self, forKey: .preview)
        error = try container.decodeIfPresent(String.self, forKey: .error)
    }

    /// No further listener events are expected for this request.
    var isSettled: Bool {
        status == .idle || status == .ready || status == .failed
    }
}
