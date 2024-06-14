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

        #expect(output.runtimes.count == 1)
        #expect(mockExecutor.receivedArguments == ["simctl", "list", "runtimes", "-j"])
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
        "runtimes" : [
            {
              "bundlePath" : "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS.simruntime",
              "buildversion" : "20A360",
              "platform" : "iOS",
              "runtimeRoot" : "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Library/Developer/CoreSimulator/Profiles/Runtimes/iOS.simruntime/Contents/Resources/RuntimeRoot",
              "identifier" : "com.apple.CoreSimulator.SimRuntime.iOS-16-0",
              "version" : "16.0",
              "isInternal" : false,
              "isAvailable" : true,
              "name" : "iOS 16.0",
              "supportedDeviceTypes" : [
                {
                  "bundlePath" : "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Library/Developer/CoreSimulator/Profiles/DeviceTypes/iPhone 8.simdevicetype",
                  "name" : "iPhone 8",
                  "identifier" : "com.apple.CoreSimulator.SimDeviceType.iPhone-8",
                  "productFamily" : "iPhone"
                },
                {
                  "bundlePath" : "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Library/Developer/CoreSimulator/Profiles/DeviceTypes/iPhone 8 Plus.simdevicetype",
                  "name" : "iPhone 8 Plus",
                  "identifier" : "com.apple.CoreSimulator.SimDeviceType.iPhone-8-Plus",
                  "productFamily" : "iPhone"
                },
                {
                  "bundlePath" : "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Library/Developer/CoreSimulator/Profiles/DeviceTypes/iPhone X.simdevicetype",
                  "name" : "iPhone X",
                  "identifier" : "com.apple.CoreSimulator.SimDeviceType.iPhone-X",
                  "productFamily" : "iPhone"
                }
              ]
            }
        ]
    }
    """
}
