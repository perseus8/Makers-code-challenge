#if canImport(SwiftUI) && os(iOS)
import SwiftUI
import GitHubAutocomplete

@main
struct DemoApp: App {
    var body: some Scene {
        WindowGroup {
            NavigationStack {
                GitHubAutocompleteView { selection in
                    print("Selected: \(selection.title)")
                }
                .navigationTitle("GitHub Search")
            }
        }
    }
}
#endif
