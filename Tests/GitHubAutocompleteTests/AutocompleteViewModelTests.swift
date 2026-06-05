import XCTest
@testable import GitHubAutocomplete

@MainActor
final class AutocompleteViewModelTests: XCTestCase {

    func test_belowMinimumCharacters_staysIdle_andDoesNotSearch() async {
        let spy = SpySearchService(outcome: .success([Fixture.user("octocat", id: 1)]))
        let sut = makeSUT(service: spy)

        sut.updateQuery("oc")
        await sut.searchTask?.value

        XCTAssertEqual(sut.state, .idle)
        let queries = await spy.queries()
        XCTAssertTrue(queries.isEmpty)
    }

    func test_successfulSearch_publishesLoadedState() async {
        let results = [Fixture.user("zzz", id: 1), Fixture.repo("Alpha", id: 2)]
        let spy = SpySearchService(outcome: .success(results))
        let sut = makeSUT(service: spy)

        sut.updateQuery("abc")
        await sut.searchTask?.value

        guard case .loaded(let loaded) = sut.state else {
            return XCTFail("Expected .loaded, got \(sut.state)")
        }
        XCTAssertEqual(loaded, results)
        let queries = await spy.queries()
        XCTAssertEqual(queries, ["abc"])
    }

    func test_noResults_publishesEmptyState() async {
        let spy = SpySearchService(outcome: .success([]))
        let sut = makeSUT(service: spy)

        sut.updateQuery("abc")
        await sut.searchTask?.value

        XCTAssertEqual(sut.state, .empty)
    }

    func test_failure_publishesFailedStateWithUserMessage() async {
        let spy = SpySearchService(outcome: .failure(.rateLimited))
        let sut = makeSUT(service: spy)

        sut.updateQuery("abc")
        await sut.searchTask?.value

        XCTAssertEqual(sut.state, .failed(GitHubSearchError.rateLimited.userMessage))
    }

    func test_rapidInput_onlySearchesForLatestQuery() async {
        let spy = SpySearchService(outcome: .success([]))
        let sut = makeSUT(service: spy)

        sut.updateQuery("ab")
        sut.updateQuery("abc")
        sut.updateQuery("abcd")

        await sut.searchTask?.value

        let queries = await spy.queries()
        XCTAssertEqual(queries, ["abcd"])
    }

    func test_clear_cancelsWorkAndResetsToIdle() async {
        let spy = SpySearchService(outcome: .success([Fixture.user("octocat", id: 1)]))
        let sut = makeSUT(service: spy)

        sut.updateQuery("abc")
        sut.clear()
        await sut.searchTask?.value

        XCTAssertEqual(sut.query, "")
        XCTAssertEqual(sut.state, .idle)
    }

    private func makeSUT(service: GitHubSearchServing) -> AutocompleteViewModel {
        AutocompleteViewModel(
            service: service,
            minimumCharacters: 3,
            debounceInterval: .milliseconds(1)
        )
    }
}
