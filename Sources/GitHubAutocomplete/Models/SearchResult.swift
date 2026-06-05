import Foundation

public enum SearchResult: Identifiable, Equatable, Hashable, Sendable {
    case user(GitHubUser)
    case repository(GitHubRepository)

    public var id: String {
        switch self {
        case .user(let user): return "user-\(user.id)"
        case .repository(let repo): return "repo-\(repo.id)"
        }
    }

    public var sortKey: String {
        switch self {
        case .user(let user): return user.login
        case .repository(let repo): return repo.name
        }
    }

    public var title: String {
        switch self {
        case .user(let user): return user.login
        case .repository(let repo): return repo.fullName
        }
    }

    public var subtitle: String {
        switch self {
        case .user:
            return "User"
        case .repository(let repo):
            if let description = repo.description, !description.isEmpty {
                return description
            }
            return "Repository · ★ \(repo.stargazersCount)"
        }
    }

    public var avatarURL: URL? {
        switch self {
        case .user(let user): return user.avatarURL
        case .repository(let repo): return repo.owner.avatarURL
        }
    }
}

extension Array where Element == SearchResult {
    func sortedAlphabetically() -> [SearchResult] {
        sorted { lhs, rhs in
            switch lhs.sortKey.localizedCaseInsensitiveCompare(rhs.sortKey) {
            case .orderedAscending: return true
            case .orderedDescending: return false
            case .orderedSame: return lhs.id < rhs.id
            }
        }
    }
}
