// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ReviewMD",
    platforms: [
        .macOS(.v13),
        .iOS(.v16)
    ],
    products: [
        .executable(
            name: "ReviewMD",
            targets: ["ReviewMD"]
        )
    ],
    dependencies: [
        // 使用 cmark-gfm 来解析 Markdown
        .package(url: "https://github.com/apple/swift-markdown.git", from: "0.3.0")
    ],
    targets: [
        .executableTarget(
            name: "ReviewMD",
            dependencies: [
                .product(name: "Markdown", package: "swift-markdown")
            ]
        )
    ]
)
