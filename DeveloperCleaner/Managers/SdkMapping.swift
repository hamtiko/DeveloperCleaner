//
//  SdkMapping.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 16.12.2024.
//

import Foundation

final actor SdkMapping: Sendable {

    private static let applicationSupportDirectoryURL = FileManager.default
        .urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        .appendingPathComponent("DeveloperCleaner")
    private static let mapCacheURL = applicationSupportDirectoryURL.appendingPathComponent("SdkMapping.plist")
    private var seedNumbers: [String: Int] = [:]

    init() {
        var path = Self.mapCacheURL.path
        if !FileManager.default.fileExists(atPath: path) {
            path = Bundle.main.path(forResource: "SdkMapping", ofType: "plist")!
        }

        if let data = FileManager.default.contents(atPath: path) {
            Task.detached {
                await self.loadMapping(from: data)
            }
            Task.detached {
                do {
                    try await self.downloadMapping()
                } catch {
                    print("Failed to download the latest mapping: \(error)")
                }
            }
        }
    }

    private func loadMapping(from data: Data) {
        if let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let mappings = plist["sdkToSeedMappings"] as? [[String: Any]]
        {
            for mapping in mappings {
                if let version = mapping["buildUpdate"] as? String, let seed = mapping["seedNumber"] as? Int {
                    seedNumbers[version] = seed
                }
            }
        }
    }

    private func downloadMapping() async throws {
        // Download the latest mapping from the server.
        let url = "https://devimages-cdn.apple.com/downloads/xcode/simulators/index2.dvtdownloadableindex"
        let request = URLRequest(url: URL(string: url)!)
        let (data, _) = try await URLSession.shared.data(for: request)
        loadMapping(from: data)
        if !FileManager.default.fileExists(atPath: Self.applicationSupportDirectoryURL.path) {
            try FileManager.default.createDirectory(
                at: Self.applicationSupportDirectoryURL,
                withIntermediateDirectories: true
            )
        }
        try data.write(to: Self.mapCacheURL)
    }

    func suffix(for version: String) -> String {
        guard let seed = seedNumbers[version], seed > 1 else { return "" }
        return "(beta \(seed))"
    }
}
