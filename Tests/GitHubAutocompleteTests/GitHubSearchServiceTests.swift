import XCTest
@testable import GitHubAutocomplete

final class GitHubSearchServiceTests: XCTestCase {

    private var service: GitHubSearchService!

    override func setUp() {
        super.setUp()
        service = GitHubSearchService(
            session: MockURLProtocol.makeSession(),
            resultLimit: 50,
            baseURL: URL(string: "https://example.test")!
        )
    }

    override func tearDown() {
        MockURLProtocol.requestHandler = nil
        service = nil
        super.tearDown()
    }

    func test_search_combinesUsersAndRepos_sortedAlphabetically() async throws {
        MockURLProtocol.requestHandler = { request in
            let path = request.url?.path ?? ""
            let json: String
            if path.contains("users") {
                json = """
                { "items": [
                    { "id": 1, "login": "zebra" },
                    { "id": 2, "login": "apple" }
                ] }
                """
            } else {
                json = """
                { "items": [
                    { "id": 3, "name": "Mango", "full_name": "o/Mango",
                      "owner": { "id": 9, "login": "o" }, "stargazers_count": 5 }
                ] }
                """
            }
            return (HTTPURLResponse.make(url: request.url!, statusCode: 200), Data(json.utf8))
        }

        let results = try await service.search(matching: "fruit")

        XCTAssertEqual(results.map(\.sortKey), ["apple", "Mango", "zebra"])
        XCTAssertEqual(results.count, 3)
    }

    func test_search_sendsQuery_withPerPage50() async throws {
        var capturedURLs: [URL] = []
        MockURLProtocol.requestHandler = { request in
            capturedURLs.append(request.url!)
            let json = #"{ "items": [] }"#
            return (HTTPURLResponse.make(url: request.url!, statusCode: 200), Data(json.utf8))
        }

        _ = try await service.search(matching: "abc")

        XCTAssertEqual(capturedURLs.count, 2)
        for url in capturedURLs {
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            XCTAssertEqual(items.first { $0.name == "q" }?.value, "abc")
            XCTAssertEqual(items.first { $0.name == "per_page" }?.value, "50")
        }
    }

    func test_search_rateLimited_throwsRateLimitedError() async {
        MockURLProtocol.requestHandler = { request in
            (HTTPURLResponse.make(url: request.url!, statusCode: 403), Data("{}".utf8))
        }

        await assertThrows(GitHubSearchError.rateLimited) {
            _ = try await self.service.search(matching: "abc")
        }
    }

    func test_search_serverError_throwsServerErrorWithStatusCode() async {
        MockURLProtocol.requestHandler = { request in
            (HTTPURLResponse.make(url: request.url!, statusCode: 500), Data("{}".utf8))
        }

        await assertThrows(GitHubSearchError.server(statusCode: 500)) {
            _ = try await self.service.search(matching: "abc")
        }
    }

    func test_search_malformedJSON_throwsDecodingError() async {
        MockURLProtocol.requestHandler = { request in
            (HTTPURLResponse.make(url: request.url!, statusCode: 200), Data("not json".utf8))
        }

        await assertThrows(GitHubSearchError.decoding) {
            _ = try await self.service.search(matching: "abc")
        }
    }

    func test_search_emptyQuery_throwsInvalidQuery_withoutHittingNetwork() async {
        MockURLProtocol.requestHandler = { _ in
            XCTFail("Network should not be hit for an empty query")
            throw GitHubSearchError.network
        }

        await assertThrows(GitHubSearchError.invalidQuery) {
            _ = try await self.service.search(matching: "   ")
        }
    }

    private func assertThrows(
        _ expected: GitHubSearchError,
        _ block: () async throws -> Void,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        do {
            try await block()
            XCTFail("Expected \(expected) but no error was thrown", file: file, line: line)
        } catch let error as GitHubSearchError {
            XCTAssertEqual(error, expected, file: file, line: line)
        } catch {
            XCTFail("Expected \(expected) but got \(error)", file: file, line: line)
        }
    }
}
