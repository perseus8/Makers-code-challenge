# GitHubAutocomplete

A small, reusable **native iOS (SwiftUI)** autocomplete component that searches
GitHub **users and repositories** as you type, merges them into one
alphabetically-sorted list, and shows clear loading / empty / error states.

No third-party autocomplete library is used — only Foundation, SwiftUI, and
Swift Concurrency.

---

## Requirements coverage

| Requirement | Where |
| --- | --- |
| No existing autocomplete library | Pure SwiftUI + URLSession |
| Minimum 3 characters to start search | `AutocompleteViewModel(minimumCharacters: 3)` |
| Fetch both users and repositories | `GitHubSearchService` calls `/search/users` and `/search/repositories` concurrently (`async let`) |
| Combine into one list, sorted alphabetically by repo name / login | `SearchResult.sortKey` + `Array.sortedAlphabetically()` |
| Limit 50 items per request | `per_page=50` (`resultLimit`, capped at GitHub's 100) |
| Loading / empty / error feedback | `AutocompleteViewModel.ViewState` → rendered by `GitHubAutocompleteView` |
| Handle rapid input | Debounce (300 ms) **+** cancel-in-flight: each keystroke supersedes the previous request |
| Reusable, not screen-specific | Injectable service, configurable thresholds, `onSelect` callback |
| Test snippet | `Tests/GitHubAutocompleteTests` (see below) |

## Architecture

```
SwiftUI View ── GitHubAutocompleteView      (presentation, state → views)
        │
   ViewModel ── AutocompleteViewModel        (@MainActor: debounce, cancel, ViewState)
        │
    Service  ── GitHubSearchServing (protocol)
               └ GitHubSearchService          (URLSession, concurrent fetch, map+sort)
        │
    Models   ── GitHubUser / GitHubRepository / SearchResult (unified, sortable)
```

- **MVVM with a protocol-backed service** so every layer is independently
  testable and the component isn't bound to `URLSession` or a single screen.
- **`SearchResult` enum** normalises the two different API shapes into one type
  the list can render and sort uniformly.
- **Swift Concurrency** end-to-end: the two endpoints run in parallel via
  `async let`; cancellation propagates from the view model's task down into
  `URLSession`.

### Rapid-input handling

Two complementary mechanisms:

1. **Debounce** — wait 300 ms (configurable) after the last keystroke before
   firing, so a burst of typing produces at most one request.
2. **Cancel-in-flight** — every `updateQuery` cancels the previous task, so even
   a request that already started is abandoned when a newer character arrives.
   Cancelled work never overwrites the UI state of the latest query.

## Usage

```swift
import GitHubAutocomplete

GitHubAutocompleteView { selection in
    // selection is a SearchResult (.user or .repository)
    print("Picked \(selection.title)")
}
```

Reuse with custom configuration / a mocked service (e.g. previews, tests, or
GitHub Enterprise):

```swift
GitHubAutocompleteView(
    service: GitHubSearchService(resultLimit: 25,
                                 baseURL: URL(string: "https://ghe.corp/api/v3")!),
    minimumCharacters: 3,
    debounceInterval: .milliseconds(250),
    placeholder: "Find repos & people"
)
```

See [`Example/DemoApp.swift`](Example/DemoApp.swift) for an embeddable host app.

## Testing

The challenge asks for a meaningful snippet showing how the code is tested.
Tests live in `Tests/GitHubAutocompleteTests/` and cover all three layers
**without touching the network**:

- **Service** (`GitHubSearchServiceTests`) — drives the *real* `URLSession` +
  JSON decoding through a stubbed transport (`MockURLProtocol`): combine + sort,
  `per_page=50`, rate-limit (403), server error, malformed JSON, and the
  empty-query short-circuit.
- **View model** (`AutocompleteViewModelTests`) — min-length gating, loaded /
  empty / error states, `clear()`, and the rapid-input guarantee that only the
  latest query reaches the service (via an actor-based `SpySearchService`).
- **Sorting** (`SearchResultSortingTests`) — case-insensitive ordering and
  deterministic tie-breaking.

Representative example — *rapid typing collapses to a single request*:

```swift
func test_rapidInput_onlySearchesForLatestQuery() async {
    let spy = SpySearchService(outcome: .success([]))
    let sut = AutocompleteViewModel(service: spy,
                                    minimumCharacters: 3,
                                    debounceInterval: .milliseconds(1))

    sut.updateQuery("ab")    // below minimum -> ignored
    sut.updateQuery("abc")   // superseded before debounce elapses
    sut.updateQuery("abcd")  // the only one that should reach the service

    await sut.searchTask?.value

    let queries = await spy.queries()
    XCTAssertEqual(queries, ["abcd"])
}
```

Run the suite (macOS, or in CI):

```bash
swift test
```

> Note: the package declares `macOS(.v13)` in addition to `iOS(.v16)` purely so
> the logic/networking/view-model tests run from the command line / CI without a
> simulator. The SwiftUI views are guarded with `#if os(iOS)`, so the macOS test
> build compiles the models, service, and view model only.

## Notes & trade-offs

- Uses GitHub's **unauthenticated** search API (10 req/min). The 403/429 path is
  mapped to a friendly "rate limit reached" state. A real app would inject a
  token via a request adapter on `GitHubSearchService`.
- If *either* endpoint fails the whole search reports an error, which keeps the
  UX simple. Partial results (e.g. users succeed, repos rate-limited) would be a
  natural enhancement.
