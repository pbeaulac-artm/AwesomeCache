// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "AwesomeCache",
    platforms: [
        .iOS("17.6"),
        .tvOS("17.6"),
        .watchOS("10.6"),
        .macOS("14.6")
    ],
    products: [
        .library(name: "AwesomeCache", targets: ["AwesomeCache"])
    ],
    targets: [
        .target(
            name: "AwesomeCache",
            path: "AwesomeCache",
            exclude: ["Info.plist", "AwesomeCache.h"],
            sources: ["Cache.swift", "CacheObject.swift"]
        )
    ]
)
