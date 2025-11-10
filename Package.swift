// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "HomeVault",
    platforms: [
        .macOS(.v13) // Requires macOS 13.0 (Ventura) or later for modern CryptoKit features
    ],
    products: [
        // The main macOS application
        .executable(
            name: "HomeVault",
            targets: ["Client"]
        ),
        // The server component (can be run standalone or embedded)
        .library(
            name: "HomeVaultServer",
            targets: ["Server"]
        ),
        // Shared utilities and encryption
        .library(
            name: "HomeVaultShared",
            targets: ["Shared"]
        ),
    ],
    dependencies: [
        // Vapor - Swift server framework for HTTP/WebSocket server
        .package(url: "https://github.com/vapor/vapor.git", from: "4.89.0"),
        // SQLite driver for Vapor
        .package(url: "https://github.com/vapor/fluent-sqlite-driver.git", from: "4.3.0"),
        // Fluent ORM for database operations
        .package(url: "https://github.com/vapor/fluent.git", from: "4.8.0"),
    ],
    targets: [
        // MARK: - Shared Target
        // Core encryption, models, and utilities used by both client and server
        .target(
            name: "Shared",
            dependencies: [],
            path: "Sources/Shared",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),

        // MARK: - Server Target
        // Backend server handling file storage, encryption, and API
        .target(
            name: "Server",
            dependencies: [
                "Shared",
                .product(name: "Vapor", package: "vapor"),
                .product(name: "Fluent", package: "fluent"),
                .product(name: "FluentSQLiteDriver", package: "fluent-sqlite-driver"),
            ],
            path: "Sources/Server",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),

        // MARK: - Client Target
        // macOS native app with menu bar interface and sync engine
        .executableTarget(
            name: "Client",
            dependencies: [
                "Shared",
                "Server",
            ],
            path: "Sources/Client",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),

        // MARK: - Test Targets
        .testTarget(
            name: "SharedTests",
            dependencies: ["Shared"],
            path: "Tests/SharedTests"
        ),
        .testTarget(
            name: "ServerTests",
            dependencies: ["Server", "Shared"],
            path: "Tests/ServerTests"
        ),
        .testTarget(
            name: "ClientTests",
            dependencies: ["Client", "Shared"],
            path: "Tests/ClientTests"
        ),
    ]
)
