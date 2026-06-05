#if os(iOS)
import SwiftUI

public struct GitHubAutocompleteView: View {

    @StateObject private var viewModel: AutocompleteViewModel
    private let placeholder: String
    private let onSelect: (SearchResult) -> Void

    public init(
        service: GitHubSearchServing = GitHubSearchService(),
        minimumCharacters: Int = 3,
        debounceInterval: Duration = .milliseconds(300),
        placeholder: String = "Search users & repositories",
        onSelect: @escaping (SearchResult) -> Void = { _ in }
    ) {
        _viewModel = StateObject(wrappedValue: AutocompleteViewModel(
            service: service,
            minimumCharacters: minimumCharacters,
            debounceInterval: debounceInterval
        ))
        self.placeholder = placeholder
        self.onSelect = onSelect
    }

    public var body: some View {
        VStack(spacing: 0) {
            searchField
            Divider()
            content
        }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField(placeholder, text: Binding(
                get: { viewModel.query },
                set: { viewModel.updateQuery($0) }
            ))
            .textInputAutocapitalization(.never)
            .disableAutocorrection(true)
            .submitLabel(.search)

            if !viewModel.query.isEmpty {
                Button {
                    viewModel.clear()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(12)
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle:
            placeholderState(
                icon: "magnifyingglass",
                title: "Search GitHub",
                message: "Enter at least 3 characters to find users and repositories."
            )

        case .loading:
            VStack(spacing: 12) {
                ProgressView()
                Text("Searching…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Searching")

        case .empty:
            placeholderState(
                icon: "questionmark.circle",
                title: "No results",
                message: "We couldn't find anything matching “\(viewModel.query)”."
            )

        case .failed(let message):
            placeholderState(
                icon: "exclamationmark.triangle",
                title: "Something went wrong",
                message: message,
                action: ("Try Again", { viewModel.updateQuery(viewModel.query) })
            )

        case .loaded(let results):
            List(results) { result in
                Button {
                    onSelect(result)
                } label: {
                    SearchResultRow(result: result)
                }
                .buttonStyle(.plain)
            }
            .listStyle(.plain)
        }
    }

    private func placeholderState(
        icon: String,
        title: String,
        message: String,
        action: (title: String, handler: () -> Void)? = nil
    ) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if let action {
                Button(action.title, action: action.handler)
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 4)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
#endif
