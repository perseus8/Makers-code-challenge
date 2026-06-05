import Foundation

public protocol GitHubSearchServing: Sendable {
    func search(matching query: String) async throws -> [SearchResult]
}

public final class GitHubSearchService: GitHubSearchServing {

    private let session: URLSession
    private let resultLimit: Int
    private let baseURL: URL

    public init(
        session: URLSession = .shared,
        resultLimit: Int = 50,
        baseURL: URL = URL(string: "https://api.github.com")!
    ) {
        self.session = session
        self.resultLimit = min(max(resultLimit, 1), 100)
        self.baseURL = baseURL
    }

    public func search(matching query: String) async throws -> [SearchResult] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw GitHubSearchError.invalidQuery }

        async let users = fetch(path: "/search/users", query: trimmed, as: GitHubUser.self)
        async let repos = fetch(path: "/search/repositories", query: trimmed, as: GitHubRepository.self)

        let combined = try await users.map(SearchResult.user)
            + repos.map(SearchResult.repository)

        return combined.sortedAlphabetically()
    }

    private struct SearchResponse<Item: Decodable>: Decodable {
        let items: [Item]
    }

    private func fetch<Item: Decodable>(
        path: String,
        query: String,
        as: Item.Type
    ) async throws -> [Item] {
        let request = try makeRequest(path: path, query: query)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch {
            throw GitHubSearchError.network
        }

        guard let http = response as? HTTPURLResponse else {
            throw GitHubSearchError.network
        }

        switch http.statusCode {
        case 200...299:
            break
        case 403, 429:
            throw GitHubSearchError.rateLimited
        default:
            throw GitHubSearchError.server(statusCode: http.statusCode)
        }

        do {
            return try JSONDecoder().decode(SearchResponse<Item>.self, from: data).items
        } catch {
            throw GitHubSearchError.decoding
        }
    }

    private func makeRequest(path: String, query: String) throws -> URLRequest {
        guard var components = URLComponents(
            url: baseURL.appendingPathComponent(path),
            resolvingAgainstBaseURL: false
        ) else {
            throw GitHubSearchError.invalidQuery
        }
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "per_page", value: String(resultLimit))
        ]
        guard let url = components.url else { throw GitHubSearchError.invalidQuery }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        return request
    }
}
