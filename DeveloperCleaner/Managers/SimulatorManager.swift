//
//  SimulatorManager.swift
//  SimpleCleaner
//
//  Created by Tigran Hambardzumyan on 2022-10-25.
//

import Foundation
import Dependencies

protocol AnySimulatorManager: Sendable {
    func list() async throws -> SimulatorList
    func delete(by ids: [String]) async throws
    func deleteUnavailable() async throws
    func deleteAll() async throws
    func erase(by ids: [String]) async throws
    func eraseAll() async throws
}

enum SimulatorManagerError: Error {
    case emptyOutput
    case invalidInput
}

struct SimulatorManager: AnySimulatorManager {
    private static let url = URL(fileURLWithPath: "/usr/bin/xcrun")
    private static let decoder = JSONDecoder()

    @Dependency(\.executor) var executor

    /// Lists all available simulators.
    /// - Returns: A list of available simulators.
    /// - Throws: An error if the process fails to run or the output is empty.
    func list() async throws -> SimulatorList {
        let output = try await exec(arguments: ["simctl", "list", "devices", "-j"])
        guard !output.isEmpty, let data = output.data(using: .utf8) else {
            throw SimulatorManagerError.emptyOutput
        }
        return try Self.decoder.decode(SimulatorList.self, from: data)
    }

    /// Deletes simulators by their IDs.
    /// - Parameter ids: The IDs of the simulators to delete.
    /// - Throws: An error if the IDs are empty or the process fails to run.
    func delete(by ids: [String]) async throws {
        if ids.isEmpty || ids.allSatisfy({ $0.isEmpty }) {
            throw SimulatorManagerError.invalidInput
        }
        let arguments = ["simctl", "delete"] + ids
        try await exec(arguments: arguments)
    }

    /// Deletes all unavailable simulators.
    /// - Throws: An error if the process fails to run.
    func deleteUnavailable() async throws {
        try await exec(arguments: ["simctl", "delete", "unavailable"])
    }

    /// Deletes all simulators.
    /// - Throws: An error if the process fails to run.
    func deleteAll() async throws {
        try await exec(arguments: ["simctl", "delete", "all"])
    }

    /// Erases storage of simulators by their IDs.
    /// - Parameter ids: The IDs of the simulators to erase.
    /// - Throws: An error if the IDs are empty or the process fails to run.
    func erase(by ids: [String]) async throws {
        if ids.isEmpty || ids.allSatisfy({ $0.isEmpty }) {
            throw SimulatorManagerError.invalidInput
        }
        let arguments = ["simctl", "erase"] + ids
        try await exec(arguments: arguments)
    }
    
    /// Erases storage of all simulators.
    /// - Throws: An error if the process fails to run.
    func eraseAll() async throws {
        try await exec(arguments: ["simctl", "erase", "all"])
    }

    @discardableResult
    private func exec(arguments: [String]) async throws -> String {
        try await executor.run(Self.url, arguments: arguments)
    }
}

struct SimulatorList: Decodable, Equatable {
    let devices: [String: [Device]]
}

struct Device: Decodable, Equatable {
    let availabilityError: String?
    let dataPath: String
    let dataPathSize: Int64
    let logPath: String
    let udid: String
    let isAvailable: Bool
    let deviceTypeIdentifier: String?
    let state: String
    let name: String
}
