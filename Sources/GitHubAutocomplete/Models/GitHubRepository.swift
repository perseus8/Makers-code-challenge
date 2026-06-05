import Foundation

public struct GitHubRepository: Decodable, Equatable, Hashable, Sendable {
    public let id: Int
    public let name: String
    public let fullName: String
    public let owner: GitHubUser
    public let description: String?
    public let stargazersCount: Int
    public let htmlURL: URL?

    public init(
        id: Int,
        name: String,
        fullName: String,
        owner: GitHubUser,
        description: String? = nil,
        stargazersCount: Int = 0,
        htmlURL: URL? = nil
    ) {
        self.id = id
        self.name = name
        self.fullName = fullName
        self.owner = owner
        self.description = description
        self.stargazersCount = stargazersCount
        self.htmlURL = htmlURL
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case fullName = "full_name"
        case owner
        case description
        case stargazersCount = "stargazers_count"
        case htmlURL = "html_url"
    }
}
