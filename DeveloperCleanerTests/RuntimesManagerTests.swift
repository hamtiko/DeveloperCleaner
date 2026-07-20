//
//  RuntimesManagerTests.swift
//  DeveloperCleanerTests
//
//  Created by Tigran Hambardzumyan on 13.06.24.
//

import Foundation
import Testing
import Dependencies

@testable import DeveloperCleaner

struct RuntimesManagerTests {

    private var sut: RuntimesManager!
    private let mockExecutor = AnyExecutorMock()

    init() {
        sut = withDependencies {
            $0.executor = mockExecutor
        } operation: {
            RuntimesManager()
        }
    }

    @Test func listSuccess() async throws {
        mockExecutor.output = Self.validJson

        let output = try await sut.list()

        #expect(output.count == 2)
        #expect(mockExecutor.receivedArguments == expectedArguments(["runtime", "list", "-j"]))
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

    @Test func singleDeleteSuccess() async throws {
        mockExecutor.output = ""
        let runtimeIdToDelete = UUID().uuidString

        try await sut.delete(by: [runtimeIdToDelete])

        #expect(mockExecutor.receivedArguments == expectedArguments(["runtime", "delete", runtimeIdToDelete]))
    }

    @Test func multipleDeleteSuccess() async throws {
        mockExecutor.output = ""
        let runtimeIdToDelete1 = UUID().uuidString
        let runtimeIdToDelete2 = UUID().uuidString

        try await sut.delete(by: [runtimeIdToDelete1, runtimeIdToDelete2])

        let expected = expectedArguments(["runtime", "delete", runtimeIdToDelete1, runtimeIdToDelete2])

        #expect(mockExecutor.receivedArguments == expected)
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

    @Test func deleteAllSuccess() async throws {
        mockExecutor.output = ""

        try await sut.deleteAll()

        #expect(mockExecutor.receivedArguments == expectedArguments(["runtime", "delete", "all"]))
    }

    @Test func deleteAllFailure() async throws {
        mockExecutor.error = CustomExecutableError.customError

        await #expect(throws: CustomExecutableError.customError) {
            try await sut.deleteAll()
        }
    }

    /// A non-zero `simctl runtime` exit is surfaced by the executor as a
    /// `ProcessExecutionError`; the manager must propagate it rather than
    /// treat the command as a success.
    @Test func deletePropagatesNonZeroExit() async throws {
        let processError = ProcessExecutionError(
            terminationStatus: 1,
            standardError: "The runtime could not be deleted because it is in use.\n",
            standardOutput: ""
        )
        mockExecutor.error = processError

        await #expect(throws: processError) {
            try await sut.delete(by: [UUID().uuidString])
        }
    }

    @Test func deleteAllPropagatesNonZeroExit() async throws {
        let processError = ProcessExecutionError(
            terminationStatus: 70,
            standardError: "An error was encountered processing the command.\n",
            standardOutput: ""
        )
        mockExecutor.error = processError

        await #expect(throws: processError) {
            try await sut.deleteAll()
        }
    }

    enum CustomExecutableError: Error {
        case customError
    }

    /// Builds the arguments the executor is expected to receive. The manager runs everything through
    /// `/bin/zsh -c "xcrun simctl <command>"`, so the executor receives a single joined shell command string.
    private func expectedArguments(_ command: [String]) -> [String] {
        ["-c", "xcrun simctl " + command.joined(separator: " ")]
    }

    private static let validJson = try! String(
        contentsOf: testsBundle.url(forResource: "runtimes", withExtension: "json")!,
        encoding: .utf8
    )
}
