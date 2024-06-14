//
//  SimulatorManager.swift
//  SimpleCleaner
//
//  Created by Tigran Hambardzumyan on 2022-10-25.
//

import Foundation
import Dependencies

protocol AnySimulatorManager {
    func list() async throws -> SimulatorList
    func delete(by ids: [String]) async throws
    func deleteUnavailable() async throws
    func deleteAll() async throws
}

enum SimulatorManagerError: Error {
    case emptyOutput
    case invalidInput
}

final class SimulatorManager: AnySimulatorManager {
    private static let url = URL(fileURLWithPath: "/usr/bin/xcrun")
    private static let decoder = JSONDecoder()

    @Dependency(\.executor) var executor

    func list() async throws -> SimulatorList {
        let output = try await exec(arguments: ["simctl", "list", "devices", "-j"])
        guard !output.isEmpty, let data = output.data(using: .utf8) else {
            throw SimulatorManagerError.emptyOutput
        }
        return try Self.decoder.decode(SimulatorList.self, from: data)
    }

    func delete(by ids: [String]) async throws {
        if ids.isEmpty || ids.allSatisfy({ $0.isEmpty }) {
            throw SimulatorManagerError.invalidInput
        }
        let arguments = ["simctl", "delete"] + ids
        try await exec(arguments: arguments)
    }

    func deleteUnavailable() async throws {
        try await exec(arguments: ["simctl", "delete", "unavailable"])
    }

    func deleteAll() async throws {
        try await exec(arguments: ["simctl", "delete", "all"])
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
    let dataPathSize: Int
    let logPath: String
    let udid: String
    let isAvailable: Bool
    let deviceTypeIdentifier: String?
    let state: String
    let name: String
}
