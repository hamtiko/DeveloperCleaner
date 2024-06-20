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

    @Test func listSuccess() async throws {
        mockExecutor.output = Self.validJson

        let output = try await sut.list()

        #expect(output.devices.count == 2)
        #expect(mockExecutor.receivedArguments == ["simctl", "list", "devices", "-j"])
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
        let simIdToDelete = UUID().uuidString

        try await sut.delete(by: [simIdToDelete])

        #expect(mockExecutor.receivedArguments == ["simctl", "delete", simIdToDelete])
    }

    @Test func multipleDeleteSuccess() async throws {
        mockExecutor.output = ""
        let simIdToDelete1 = UUID().uuidString
        let simIdToDelete2 = UUID().uuidString

        try await sut.delete(by: [simIdToDelete1, simIdToDelete2])

        #expect(mockExecutor.receivedArguments == ["simctl", "delete", simIdToDelete1, simIdToDelete2])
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

    @Test func deleteUnavailableSuccess() async throws {
        mockExecutor.output = ""

        try await sut.deleteUnavailable()

        #expect(mockExecutor.receivedArguments == ["simctl", "delete", "unavailable"])
   }

    @Test func deleteUnavailableFailure() async throws {
        mockExecutor.error = CustomExecutableError.customError

        await #expect(throws: CustomExecutableError.customError) {
            try await sut.deleteUnavailable()
        }
    }

    @Test func deleteAllSuccess() async throws {
        mockExecutor.output = ""

        try await sut.deleteAll()

        #expect(mockExecutor.receivedArguments == ["simctl", "delete", "all"])
    }

    @Test func deleteAllFailure() async throws {
        mockExecutor.error = CustomExecutableError.customError

        await #expect(throws: CustomExecutableError.customError) {
            try await sut.deleteAll()
        }
    }

    @Test func singleEraseSuccess() async throws {
        mockExecutor.output = ""
        let simIdToErase = UUID().uuidString

        try await sut.erase(by: [simIdToErase])

        #expect(mockExecutor.receivedArguments == ["simctl", "erase", simIdToErase])
    }

    @Test func multipleEraseSuccess() async throws {
        mockExecutor.output = ""
        let simIdToErase1 = UUID().uuidString
        let simIdToErase2 = UUID().uuidString

        try await sut.erase(by: [simIdToErase1, simIdToErase2])

        #expect(mockExecutor.receivedArguments == ["simctl", "erase", simIdToErase1, simIdToErase2])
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

    @Test func eraseAllSuccess() async throws {
        mockExecutor.output = ""

        try await sut.eraseAll()

        #expect(mockExecutor.receivedArguments == ["simctl", "erase", "all"])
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

    private static let validJson: String = """
    {
        "devices" : {
            "com.apple.CoreSimulator.SimRuntime.watchOS-8-5" : [
              {
                "availabilityError" : "runtime profile not found",
                "dataPath" : "/Users/tigran/Library/Developer/CoreSimulator/Devices/7867D07B-8F95-4982-97B6-2E20CC67BFA1/data",
                "dataPathSize" : 0,
                "logPath" : "/Users/tigran/Library/Logs/CoreSimulator/7867D07B-8F95-4982-97B6-2E20CC67BFA1",
                "udid" : "7867D07B-8F95-4982-97B6-2E20CC67BFA1",
                "isAvailable" : false,
                "deviceTypeIdentifier" : "com.apple.CoreSimulator.SimDeviceType.Apple-Watch-Series-5-40mm",
                "state" : "Shutdown",
                "name" : "Apple Watch Series 5 - 40mm"
              }
            ],
            "com.apple.CoreSimulator.SimRuntime.watchOS-8-0" : [
              {
                "availabilityError" : "runtime profile not found",
                "dataPath" : "/Users/tigran/Library/Developer/CoreSimulator/Devices/82BB2854-BC24-478D-B8AD-1BC6D8D14591/data",
                "dataPathSize" : 0,
                "logPath" : "/Users/tigran/Library/Logs/CoreSimulator/82BB2854-BC24-478D-B8AD-1BC6D8D14591",
                "udid" : "82BB2854-BC24-478D-B8AD-1BC6D8D14591",
                "isAvailable" : false,
                "deviceTypeIdentifier" : "com.apple.CoreSimulator.SimDeviceType.Apple-Watch-Series-5-40mm",
                "state" : "Shutdown",
                "name" : "Apple Watch Series 5 - 40mm"
              },
              {
                "availabilityError" : "runtime profile not found",
                "dataPath" : "/Users/tigran/Library/Developer/CoreSimulator/Devices/FD8A6F06-164D-4E80-80EB-7651DFAEBA2A/data",
                "dataPathSize" : 0,
                "logPath" : "/Users/tigran/Library/Logs/CoreSimulator/FD8A6F06-164D-4E80-80EB-7651DFAEBA2A",
                "udid" : "FD8A6F06-164D-4E80-80EB-7651DFAEBA2A",
                "isAvailable" : false,
                "deviceTypeIdentifier" : "com.apple.CoreSimulator.SimDeviceType.Apple-Watch-Series-5-44mm",
                "state" : "Shutdown",
                "name" : "Apple Watch Series 5 - 44mm"
              }
            ]
        }
    }
    """
}
