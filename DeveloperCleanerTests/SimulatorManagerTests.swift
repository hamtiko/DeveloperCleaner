//
//  SimulatorManagerTests.swift
//  DeveloperCleanerTests
//
//  Created by Tigran Hambardzumyan on 11.06.24.
//

import Foundation
import Testing
import Dependencies

@testable import DeveloperCleaner

struct SimulatorManagerTests {

    private var sut: SimulatorManager!
    private let mockExecutor = AnyExecutorMock()

    init() {
        sut = withDependencies {
            $0.executor = mockExecutor
        } operation: {
            SimulatorManager()
        }
    }

    @Test(arguments: [nil, "/some/path"])
    func listSuccess(path: String?) async throws {
        mockExecutor.output = Self.validJson

        let output = try await sut.list(path: path)
        let expectedArguments = expectedShellArguments(path: path, command: ["list", "devices", "-j"])

        #expect(output.devices.count == 2)
        #expect(mockExecutor.receivedArguments == expectedArguments)
    }

    @Test func listFailure() async throws {
        mockExecutor.error = CustomExecutableError.customError
        await #expect(throws: CustomExecutableError.customError) {
            try await sut.list()
        }
    }

    @Test func listEmptyResult() async throws {
        mockExecutor.output = ""

        await #expect(throws: SimulatorManagerError.emptyOutput) {
            try await sut.list()
        }
    }

    @Test(arguments: [nil, "/some/path"])
    func singleDeleteSuccess(path: String?) async throws {
        mockExecutor.output = ""
        let simIdToDelete = UUID().uuidString

        try await sut.delete(by: [simIdToDelete], path: path)

        let expectedArguments = expectedShellArguments(path: path, command: ["delete", simIdToDelete])

        #expect(mockExecutor.receivedArguments == expectedArguments)
    }
    @Test(arguments: [nil, "/some/path"])
    func multipleDeleteSuccess(path: String?) async throws {
        mockExecutor.output = ""
        let simIdToDelete1 = UUID().uuidString
        let simIdToDelete2 = UUID().uuidString

        try await sut.delete(by: [simIdToDelete1, simIdToDelete2], path: path)

        let expectedArguments = expectedShellArguments(path: path, command: ["delete", simIdToDelete1, simIdToDelete2])

        #expect(mockExecutor.receivedArguments == expectedArguments)
    }

    @Test func deleteFailure() async throws {
        mockExecutor.error = CustomExecutableError.customError
        let simIdToDelete = UUID().uuidString

        await #expect(throws: CustomExecutableError.customError) {
            try await sut.delete(by: [simIdToDelete])
        }
    }

    @Test func deleteEmptyId() async throws {
        mockExecutor.output = ""

        await #expect(throws: SimulatorManagerError.invalidInput) {
            try await sut.delete(by: [""])
        }
    }

    @Test func deleteEmptyArray() async throws {
        mockExecutor.output = ""

        await #expect(throws: SimulatorManagerError.invalidInput) {
            try await sut.delete(by: [])
        }
    }

    @Test(arguments: [nil, "/some/path"])
    func deleteUnavailableSuccess(path: String?) async throws {
        mockExecutor.output = ""

        try await sut.deleteUnavailable(path: path)

        let expectedArguments = expectedShellArguments(path: path, command: ["delete", "unavailable"])

        #expect(mockExecutor.receivedArguments == expectedArguments)
    }

    @Test func deleteUnavailableFailure() async throws {
        mockExecutor.error = CustomExecutableError.customError

        await #expect(throws: CustomExecutableError.customError) {
            try await sut.deleteUnavailable()
        }
    }

    @Test(arguments: [nil, "/some/path"])
    func deleteAllSuccess(path: String?) async throws {
        mockExecutor.output = ""

        try await sut.deleteAll(path: path)

        let expectedArguments = expectedShellArguments(path: path, command: ["delete", "all"])

        #expect(mockExecutor.receivedArguments == expectedArguments)
    }

    @Test func deleteAllFailure() async throws {
        mockExecutor.error = CustomExecutableError.customError

        await #expect(throws: CustomExecutableError.customError) {
            try await sut.deleteAll()
        }
    }

    @Test(arguments: [nil, "/some/path"])
    func singleEraseSuccess(path: String?) async throws {
        mockExecutor.output = ""
        let simIdToErase = UUID().uuidString

        try await sut.erase(by: [simIdToErase], path: path)

        let expectedArguments = expectedShellArguments(path: path, command: ["erase", simIdToErase])

        #expect(mockExecutor.receivedArguments == expectedArguments)
    }

    @Test(arguments: [nil, "/some/path"])
    func multipleEraseSuccess(path: String?) async throws {
        mockExecutor.output = ""
        let simIdToErase1 = UUID().uuidString
        let simIdToErase2 = UUID().uuidString

        try await sut.erase(by: [simIdToErase1, simIdToErase2], path: path)

        let expectedArguments = expectedShellArguments(path: path, command: ["erase", simIdToErase1, simIdToErase2])

        #expect(mockExecutor.receivedArguments == expectedArguments)
    }

    @Test func eraseFailure() async throws {
        mockExecutor.error = CustomExecutableError.customError
        let simIdToErase = UUID().uuidString

        await #expect(throws: CustomExecutableError.customError) {
            try await sut.erase(by: [simIdToErase])
        }
    }

    @Test func eraseEmptyId() async throws {
        mockExecutor.output = ""

        await #expect(throws: SimulatorManagerError.invalidInput) {
            try await sut.erase(by: [""])
        }
    }

    @Test func eraseEmptyArray() async throws {
        mockExecutor.output = ""

        await #expect(throws: SimulatorManagerError.invalidInput) {
            try await sut.erase(by: [])
        }
    }

    @Test(arguments: [nil, "/some/path"])
    func eraseAllSuccess(path: String?) async throws {
        mockExecutor.output = ""

        try await sut.eraseAll(path: path)

        let expectedArguments = expectedShellArguments(path: path, command: ["erase", "all"])

        #expect(mockExecutor.receivedArguments == expectedArguments)
    }

    @Test func eraseAllFailure() async throws {
        mockExecutor.error = CustomExecutableError.customError

        await #expect(throws: CustomExecutableError.customError) {
            try await sut.eraseAll()
        }
    }

    enum CustomExecutableError: Error {
        case customError
    }

    private static let validJson: String = try! String(
        contentsOf: testsBundle.url(forResource: "simulators", withExtension: "json")!,
        encoding: .utf8
    )

    /// Builds the arguments the executor is expected to receive. The manager runs everything through
    /// `/bin/zsh -c "<command>"`, so the executor receives a single joined shell command string.
    private func expectedShellArguments(path: String?, command: [String]) -> [String] {
        var parts = ["xcrun", "simctl"]
        if let path {
            parts += ["--set", path]
        }
        parts += command
        return ["-c", parts.joined(separator: " ")]
    }
}
