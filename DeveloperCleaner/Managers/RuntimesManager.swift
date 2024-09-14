//
//  RuntimesManager.swift
//  SimpleCleaner
//
//  Created by Tigran Hambardzumyan on 14.09.2023.
//

import Foundation
import Dependencies

protocol AnyRuntimesManager: Sendable {
    func list() async throws -> [Runtime]
    func delete(by ids: [String]) async throws
    func deleteAll() async throws
}

struct RuntimesManager: AnyRuntimesManager {
    private static let url = URL(fileURLWithPath: "/bin/zsh")
    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    @Dependency(\.executor) var executor

    /// Lists all available runtimes.
    /// - Returns: A list of available runtimes.
    /// - Throws: An error if the process fails to run or the output is empty.
    func list() async throws -> [Runtime] {
        let output = try await exec(arguments: ["simctl", "runtime", "list", "-j"])
        guard !output.isEmpty, let data = output.data(using: .utf8) else {
            throw SimulatorManagerError.emptyOutput
        }
        let dict = try Self.decoder.decode([String: Runtime].self, from: data)
        return Array(dict.values)
    }

    /// Deletes runtimes by their IDs.
    /// - Parameter ids: The IDs of the runtimes to delete.
    /// - Throws: An error if the IDs are empty or the process fails to run.
    func delete(by ids: [String]) async throws {
        if ids.isEmpty || ids.allSatisfy({ $0.isEmpty }) {
            throw SimulatorManagerError.invalidInput
        }
        let arguments = ["simctl", "runtime", "delete"] + ids
        try await exec(arguments: arguments)
    }

    /// Deletes all runtimes.
    /// - Throws: An error if the process fails to run.
    func deleteAll() async throws {
        try await exec(arguments: ["simctl", "runtime", "delete", "all"])
    }

    @discardableResult
    private func exec(arguments: [String]) async throws -> String {
        try await executor.run(Self.url, arguments: ["-c", "xcrun " + arguments.joined(separator: " ")])
    }
}

struct Runtime: Decodable, Equatable {
    let build: String
    let deletable: Bool
    let identifier: String
    let kind: String
    let lastUsedAt: Date?
    let mountPath: String?
    let path: String
    let platformIdentifier: String
    let runtimeBundlePath: String
    let runtimeIdentifier: String
    let signatureState: String
    let sizeBytes: Int64
    let state: String
    let version: String
}
