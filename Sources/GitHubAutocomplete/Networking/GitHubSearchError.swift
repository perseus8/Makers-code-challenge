import Foundation

public enum GitHubSearchError: Error, Equatable {
    case invalidQuery
    case rateLimited
    case server(statusCode: Int)
    case network
    case decoding

    public var userMessage: String {
        switch self {
        case .invalidQuery:
            return "Type at least a few characters to search."
        case .rateLimited:
            return "GitHub rate limit reached. Please try again in a moment."
        case .server(let statusCode):
            return "GitHub returned an error (\(statusCode)). Please try again."
        case .network:
            return "No connection. Check your network and try again."
        case .decoding:
            return "Something went wrong reading the results."
        }
    }
}
