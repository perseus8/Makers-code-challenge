import XCTest
@testable import GitHubAutocomplete

final class SearchResultSortingTests: XCTestCase {

    func test_sortedAlphabetically_isCaseInsensitive_andMixesUsersAndRepos() {
        let input: [SearchResult] = [
            Fixture.user("Banana", id: 1),
            Fixture.repo("apple", id: 2),
            Fixture.user("cherry", id: 3),
            Fixture.repo("Date", id: 4)
        ]

        XCTAssertEqual(
            input.sortedAlphabetically().map(\.sortKey),
            ["apple", "Banana", "cherry", "Date"]
        )
    }

    func test_sortedAlphabetically_breaksTiesDeterministicallyById() {
        let a: SearchResult = .repository(GitHubRepository(
            id: 1, name: "swift", fullName: "a/swift",
            owner: GitHubUser(id: 99, login: "a")
        ))
        let b: SearchResult = .user(GitHubUser(id: 2, login: "swift"))

        let forward = [a, b].sortedAlphabetically()
        let reversed = [b, a].sortedAlphabetically()

        XCTAssertEqual(forward, reversed)
    }
}
