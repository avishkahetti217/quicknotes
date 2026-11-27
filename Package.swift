// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "QuickNotes",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "QuickNotes", path: "Sources/QuickNotes")
    ]
)
