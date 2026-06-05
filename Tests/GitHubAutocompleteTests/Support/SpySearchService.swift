import Foundation
@testable import GitHubAutocomplete

actor SpySearchService: GitHubSearchServing {

    enum Outcome {
        case success([SearchResult])
        case failure(GitHubSearchError)
    }

    private(set) var receivedQueries: [String] = []
    private var outcome: Outcome
    private let artificialDelay: Duration

    init(outcome: Outcome = .success([]), artificialDelay: Duration = .zero) {
        self.outcome = outcome
        self.artificialDelay = artificialDelay
    }

    func setOutcome(_ outcome: Outcome) { self.outcome = outcome }

    func queries() -> [String] { receivedQueries }

    func search(matching query: String) async throws -> [SearchResult] {
        receivedQueries.append(query)
        if artificialDelay != .zero {
            try await Task.sleep(for: artificialDelay)
        }
        try Task.checkCancellation()
        switch outcome {
        case .success(let results): return results
        case .failure(let error): throw error
        }
    }
}

enum Fixture {
    static func user(_ login: String, id: Int) -> SearchResult {
        .user(GitHubUser(id: id, login: login))
    }

    static func repo(_ name: String, id: Int, owner: String = "octocat") -> SearchResult {
        .repository(GitHubRepository(
            id: id,
            name: name,
            fullName: "\(owner)/\(name)",
            owner: GitHubUser(id: id &+ 10_000, login: owner)
        ))
    }
}
