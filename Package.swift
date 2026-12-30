// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BrowseWhere",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "BrowseWhereKit"),
        .executableTarget(name: "BrowseWhere", dependencies: ["BrowseWhereKit"]),
        .testTarget(name: "BrowseWhereKitTests", dependencies: ["BrowseWhereKit"]),
    ]
)
