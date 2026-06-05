import Foundation

public struct GitHubUser: Decodable, Equatable, Hashable, Sendable {
    public let id: Int
    public let login: String
    public let avatarURL: URL?
    public let htmlURL: URL?

    public init(id: Int, login: String, avatarURL: URL? = nil, htmlURL: URL? = nil) {
        self.id = id
        self.login = login
        self.avatarURL = avatarURL
        self.htmlURL = htmlURL
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case login
        case avatarURL = "avatar_url"
        case htmlURL = "html_url"
    }
}
