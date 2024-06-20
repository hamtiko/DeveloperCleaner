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

        #expect(mockExecutor.receivedArguments == ["simctl", "runtime", "delete", runtimeIdToDelete1, runtimeIdToDelete2])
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

    private static let validJson = """
    {
        "20D470C5-A8B4-4136-8C06-989D970AF2E4" : {
            "build" : "19A339",
            "deletable" : true,
            "identifier" : "20D470C5-A8B4-4136-8C06-989D970AF2E4",
            "kind" : "Legacy Download",
            "lastUsedAt" : "2024-01-31T10:27:58Z",
            "path" : "/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 15.0.simruntime",
            "platformIdentifier" : "com.apple.platform.iphonesimulator",
            "runtimeBundlePath" : "/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 15.0.simruntime",
            "runtimeIdentifier" : "com.apple.CoreSimulator.SimRuntime.iOS-15-0",
            "signatureState" : "Unknown",
            "sizeBytes" : 12037230592,
            "state" : "Ready",
            "version" : "15.0"
        },
        "049FD521-E55A-4CA4-9DBE-7211E8B7B89E" : {
            "build" : "21C62",
            "deletable" : true,
            "identifier" : "049FD521-E55A-4CA4-9DBE-7211E8B7B89E",
            "kind" : "Disk Image",
            "lastUsedAt" : "2024-04-04T08:18:37Z",
            "mountPath" : "/Library/Developer/CoreSimulator/Volumes/iOS_21C62",
            "path" : "/Library/Developer/CoreSimulator/Images/049FD521-E55A-4CA4-9DBE-7211E8B7B89E.dmg",
            "platformIdentifier" : "com.apple.platform.iphonesimulator",
            "runtimeBundlePath" : "/Library/Developer/CoreSimulator/Volumes/iOS_21C62/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS 17.2.simruntime",
            "runtimeIdentifier" : "com.apple.CoreSimulator.SimRuntime.iOS-17-2",
            "signatureState" : "Verified",
            "sizeBytes" : 7351124481,
            "state" : "Ready",
            "version" : "17.2"
        }
    }
    """
}
