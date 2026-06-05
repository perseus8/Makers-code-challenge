// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GitHubAutocomplete",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(name: "GitHubAutocomplete", targets: ["GitHubAutocomplete"])
    ],
    targets: [
        .target(name: "GitHubAutocomplete"),
        .testTarget(
            name: "GitHubAutocompleteTests",
            dependencies: ["GitHubAutocomplete"]
        )
    ]
)
