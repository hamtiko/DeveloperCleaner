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
        #expect(mockExecutor.receivedArguments == ["simctl", "runtime", "list", "-j"])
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

        #expect(mockExecutor.receivedArguments == ["simctl", "runtime", "delete", runtimeIdToDelete])
    }

    @Test func multipleDeleteSuccess() async throws {
        mockExecutor.output = ""
        let runtimeIdToDelete1 = UUID().uuidString
        let runtimeIdToDelete2 = UUID().uuidString

        try await sut.delete(by: [runtimeIdToDelete1, runtimeIdToDelete2])

        let expectedArguments = ["simctl", "runtime", "delete", runtimeIdToDelete1, runtimeIdToDelete2]

        #expect(mockExecutor.receivedArguments == expectedArguments)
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

        #expect(mockExecutor.receivedArguments == ["simctl", "runtime", "delete", "all"])
    }

    @Test func deleteAllFailure() async throws {
        mockExecutor.error = CustomExecutableError.customError

        await #expect(throws: CustomExecutableError.customError) {
            try await sut.deleteAll()
        }
    }

    enum CustomExecutableError: Error {
        case customError
    }

    private static let validJson = try! String(
        contentsOf: testsBundle.url(forResource: "runtimes", withExtension: "json")!,
        encoding: .utf8
    )
}
