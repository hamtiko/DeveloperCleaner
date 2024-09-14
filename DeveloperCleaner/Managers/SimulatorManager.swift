//
//  SimulatorManager.swift
//  SimpleCleaner
//
//  Created by Tigran Hambardzumyan on 2022-10-25.
//

import Foundation
import Dependencies

protocol AnySimulatorManager: Sendable {
    func list(path: String?) async throws -> SimulatorList
    func delete(by ids: [String], path: String?) async throws
    func deleteUnavailable(path: String?) async throws
    func deleteAll(path: String?) async throws
    func erase(by ids: [String], path: String?) async throws
    func eraseAll(path: String?) async throws
}

extension AnySimulatorManager {
    func list() async throws -> SimulatorList {
        try await list(path: nil)
    }

    func delete(by ids: [String]) async throws {
        try await delete(by: ids, path: nil)
    }

    func deleteUnavailable() async throws {
        try await deleteUnavailable(path: nil)
    }

    func deleteAll() async throws {
        try await deleteAll(path: nil)
    }

    func erase(by ids: [String]) async throws {
        try await erase(by: ids, path: nil)
    }

    func eraseAll() async throws {
        try await eraseAll(path: nil)
    }
}

enum SimulatorManagerError: Error {
    case emptyOutput
    case invalidInput
}

struct SimulatorManager: AnySimulatorManager {
    private static let url = URL(fileURLWithPath: "/bin/zsh")
    private static let decoder = JSONDecoder()

    @Dependency(\.executor) var executor

    /// Lists all available simulators.
    /// - Parameters:
    ///   - path: The path to the simulators directory. If `nil`, the default path is used.
    /// - Returns: A list of available simulators.
    /// - Throws: An error if the process fails to run or the output is empty.
    func list(path: String?) async throws -> SimulatorList {
        var arguments = argumentsPrefix(path: path)
        arguments += ["list", "devices", "-j"]
        let output = try await exec(arguments: arguments)
        guard !output.isEmpty, let data = output.data(using: .utf8) else {
            throw SimulatorManagerError.emptyOutput
        }
        return try Self.decoder.decode(SimulatorList.self, from: data)
    }

    /// Deletes simulators by their IDs.
    /// - Parameters:
    ///   - ids: The IDs of the simulators to delete.
    ///   - path: The path to the simulators directory. If `nil`, the default path is used.
    /// - Throws: An error if the IDs are empty or the process fails to run.
    func delete(by ids: [String], path: String?) async throws {
        if ids.isEmpty || ids.allSatisfy({ $0.isEmpty }) {
            throw SimulatorManagerError.invalidInput
        }
        var arguments = argumentsPrefix(path: path)
        arguments += ["delete"] + ids
        try await exec(arguments: arguments)
    }

    /// Deletes all unavailable simulators.
    /// - Parameters:
    ///   - path: The path to the simulators directory. If `nil`, the default path is used.
    /// - Throws: An error if the process fails to run.
    func deleteUnavailable(path: String?) async throws {
        var arguments = argumentsPrefix(path: path)
        arguments += ["delete", "unavailable"]
        try await exec(arguments: arguments)
    }

    /// Deletes all simulators.
    /// - Parameters:
    ///   - path: The path to the simulators directory. If `nil`, the default path is used.
    /// - Throws: An error if the process fails to run.
    func deleteAll(path: String?) async throws {
        var arguments = argumentsPrefix(path: path)
        arguments += ["delete", "all"]
        try await exec(arguments: arguments)
    }

    /// Erases storage of simulators by their IDs.
    /// - Parameters:
    ///   - ids: The IDs of the simulators to erase.
    ///   - path: The path to the simulators directory. If `nil`, the default path is used.
    /// - Throws: An error if the IDs are empty or the process fails to run.
    func erase(by ids: [String], path: String?) async throws {
        if ids.isEmpty || ids.allSatisfy({ $0.isEmpty }) {
            throw SimulatorManagerError.invalidInput
        }
        var arguments = argumentsPrefix(path: path)
        arguments += ["erase"] + ids
        try await exec(arguments: arguments)
    }

    /// Erases storage of all simulators.
    /// - Parameters:
    ///   - path: The path to the simulators directory. If `nil`, the default path is used.
    /// - Throws: An error if the process fails to run.
    func eraseAll(path: String?) async throws {
        var arguments = argumentsPrefix(path: path)
        arguments += ["erase", "all"]
        try await exec(arguments: arguments)
    }

    @discardableResult
    private func exec(arguments: [String]) async throws -> String {
        try await executor.run(Self.url, arguments: ["-c", arguments.joined(separator: " ")])
    }

    private func argumentsPrefix(path: String?) -> [String] {
        var arguments = ["xcrun", "simctl"]
        if let path {
            arguments += ["--set", path]
        }
        return arguments
    }
}

struct SimulatorList: Decodable, Equatable {
    let devices: [String: [Device]]
}

struct Device: Decodable, Equatable {
    let availabilityError: String?
    let dataPath: String
    let dataPathSize: Int64?
    let logPath: String
    let udid: String
    let isAvailable: Bool
    let deviceTypeIdentifier: String?
    let state: String
    let name: String
}
