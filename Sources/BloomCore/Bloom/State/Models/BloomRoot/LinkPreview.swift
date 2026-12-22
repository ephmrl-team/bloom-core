import Foundation

public nonisolated struct LinkPreview: Codable, Hashable, Sendable {
    public var url: String
    public var title: String?
    public var description: String?
    public var siteName: String?
    public var image: MediaAttachment?

    public enum CodingKeys: String, CodingKey {
        case url
        case title
        case description
        case siteName = "site_name"
        case image
    }

    public init(
        url: String,
        title: String? = nil,
        description: String? = nil,
        siteName: String? = nil,
        image: MediaAttachment? = nil
    ) {
        self.url = url
        self.title = title
        self.description = description
        self.siteName = siteName
        self.image = image
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        url = try container.decodeIfPresent(String.self, forKey: .url) ?? ""
        title = try container.decodeIfPresent(String.self, forKey: .title)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        siteName = try container.decodeIfPresent(String.self, forKey: .siteName)
        image = try? container.decodeIfPresent(MediaAttachment.self, forKey: .image)
    }
}
