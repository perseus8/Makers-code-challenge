import Foundation
import Combine

@MainActor
public final class AutocompleteViewModel: ObservableObject {

    public enum ViewState: Equatable {
        case idle
        case loading
        case loaded([SearchResult])
        case empty
        case failed(String)
    }

    @Published public private(set) var query: String = ""
    @Published public private(set) var state: ViewState = .idle

    private let service: GitHubSearchServing
    private let minimumCharacters: Int
    private let debounceInterval: Duration

    var searchTask: Task<Void, Never>?

    public init(
        service: GitHubSearchServing,
        minimumCharacters: Int = 3,
        debounceInterval: Duration = .milliseconds(300)
    ) {
        self.service = service
        self.minimumCharacters = max(minimumCharacters, 1)
        self.debounceInterval = debounceInterval
    }

    public func updateQuery(_ newValue: String) {
        query = newValue
        scheduleSearch()
    }

    public func clear() {
        searchTask?.cancel()
        searchTask = nil
        query = ""
        state = .idle
    }

    private func scheduleSearch() {
        searchTask?.cancel()

        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= minimumCharacters else {
            searchTask = nil
            state = .idle
            return
        }

        searchTask = Task { [weak self] in
            guard let self else { return }
            do {
                try await Task.sleep(for: self.debounceInterval)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            await self.performSearch(query: trimmed)
        }
    }

    private func performSearch(query: String) async {
        state = .loading
        do {
            let results = try await service.search(matching: query)
            guard !Task.isCancelled else { return }
            state = results.isEmpty ? .empty : .loaded(results)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            let message = (error as? GitHubSearchError)?.userMessage
                ?? GitHubSearchError.network.userMessage
            state = .failed(message)
        }
    }
}
