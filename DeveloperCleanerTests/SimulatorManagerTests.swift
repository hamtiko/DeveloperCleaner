//
//  SimulatorManagerTests.swift
//  SimulatorManagerTests
//
//  Created by Tigran Hambardzumyan on 2022-10-25.
//

import XCTest
import Dependencies

@testable import DeveloperCleaner

final class SimulatorManagerTests: XCTestCase {

    private var sut: SimulatorManager!

    override func setUpWithError() throws {
        try super.setUpWithError()

        sut = SimulatorManager()
    }

    override func tearDownWithError() throws {
        sut = nil

        try super.tearDownWithError()
    }

    // MARK: - List

    func testListSuccess() async throws {
        // Given
        let mock = AnyExecutorMock()
        mock.output = Self.validJson
        try await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // When
            let output = try await sut.list()

            // Then
            XCTAssertEqual(output.devices.count, 2)
            XCTAssertEqual(mock.receivedArguments, ["simctl", "list", "-j"])
        }
    }

    func testListInvalid() async {
        // Given
        let mock = AnyExecutorMock()
        await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            do {
                _ = try await sut.list()
                XCTFail("Should throw an error")
            } catch {
                guard case SimulatorManagerError.unknown = error else {
                    return XCTFail("Wrong error thrown")
                }
            }
        }
    }

    func testListError() async {
        // Given
        let mock = AnyExecutorMock()
        mock.error = "Some message"
        await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            do {
                _ = try await sut.list()
                XCTFail("Should throw an error")
            } catch {
                guard case SimulatorManagerError.commandError(let message) = error else {
                    return XCTFail("Wrong error thrown")
                }
                XCTAssertEqual(message, "Some message")
            }
        }
    }

    func testListThrows() async {
        // Given
        let mock = AnyThrowableExecutorMock()
        mock.error = SimulatorManagerError.commandError(message: "custom thrown error")
        await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            do {
                _ = try await sut.list()
                XCTFail("Should throw an error")
            } catch {
                guard case SimulatorManagerError.commandError(let message) = error else {
                    return XCTFail("Wrong error thrown")
                }
                XCTAssertEqual(message, "custom thrown error")
            }
        }
    }

    // MARK: - Delete

    // MARK: By id

    func testSingleDeleteSuccess() async throws {
        // Given
        let mock = AnyExecutorMock()
        let simIdToDelete = UUID().uuidString

        try await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            try await sut.delete(by: [simIdToDelete])

            // Then
            XCTAssertEqual(mock.receivedArguments, ["simctl", "delete", simIdToDelete])
        }
    }

    func testMultipleDeleteSuccess() async throws {
        // Given
        let mock = AnyExecutorMock()
        let simIdToDelete1 = UUID().uuidString
        let simIdToDelete2 = UUID().uuidString

        try await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            try await sut.delete(by: [simIdToDelete1, simIdToDelete2])

            // Then
            XCTAssertEqual(mock.receivedArguments, ["simctl", "delete", simIdToDelete1, simIdToDelete2])
        }
    }

    func testDeleteError() async {
        // Given
        let mock = AnyExecutorMock()
        mock.errorMessage = "Some message"
        await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            do {
                try await sut.delete(by: [""])
                XCTFail("Should throw an error")
            } catch {
                guard case SimulatorManagerError.commandError(let message) = error else {
                    return XCTFail("Wrong error thrown")
                }
                XCTAssertEqual(message, "Some message")
            }
        }
    }

    func testDeleteThrows() async {
        // Given
        let mock = AnyThrowableExecutorMock()
        mock.error = SimulatorManagerError.commandError(message: "custom thrown error")
        await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            do {
                try await sut.delete(by: [""])
                XCTFail("Should throw an error")
            } catch {
                guard case SimulatorManagerError.commandError(let message) = error else {
                    return XCTFail("Wrong error thrown")
                }
                XCTAssertEqual(message, "custom thrown error")
            }
        }
    }

    // MARK: Unavailable

    func testUnavailableDeleteSuccess() async throws {
        // Given
        let mock = AnyExecutorMock()

        try await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            try await sut.deleteUnavailable()

            // Then
            XCTAssertEqual(mock.receivedArguments, ["simctl", "delete", "unavailable"])
        }
    }

    func testUnavailableDeleteError() async {
        // Given
        let mock = AnyExecutorMock()
        mock.errorMessage = "Some message"
        await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            do {
                try await sut.deleteUnavailable()
                XCTFail("Should throw an error")
            } catch {
                guard case SimulatorManagerError.commandError(let message) = error else {
                    return XCTFail("Wrong error thrown")
                }
                XCTAssertEqual(message, "Some message")
            }
        }
    }

    func testUnavailableDeleteThrows() async {
        // Given
        let mock = AnyThrowableExecutorMock()
        mock.error = SimulatorManagerError.commandError(message: "custom thrown error")
        await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            do {
                try await sut.deleteUnavailable()
                XCTFail("Should throw an error")
            } catch {
                guard case SimulatorManagerError.commandError(let message) = error else {
                    return XCTFail("Wrong error thrown")
                }
                XCTAssertEqual(message, "custom thrown error")
            }
        }
    }

    // MARK: All

    func testAllDeleteSuccess() async throws {
        // Given
        let mock = AnyExecutorMock()

        try await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            try await sut.deleteAll()

            // Then
            XCTAssertEqual(mock.receivedArguments, ["simctl", "delete", "all"])
        }
    }

    func testAllDeleteError() async {
        // Given
        let mock = AnyExecutorMock()
        mock.errorMessage = "Some message"
        await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            do {
                try await sut.deleteAll()
                XCTFail("Should throw an error")
            } catch {
                guard case SimulatorManagerError.commandError(let message) = error else {
                    return XCTFail("Wrong error thrown")
                }
                XCTAssertEqual(message, "Some message")
            }
        }
    }

    func testAllDeleteThrows() async {
        // Given
        let mock = AnyThrowableExecutorMock()
        mock.error = SimulatorManagerError.commandError(message: "custom thrown error")
        await DependencyValues.withValues {
            $0.executor = mock
        } operation: {
            // Then
            do {
                try await sut.deleteAll()
                XCTFail("Should throw an error")
            } catch {
                guard case SimulatorManagerError.commandError(let message) = error else {
                    return XCTFail("Wrong error thrown")
                }
                XCTAssertEqual(message, "custom thrown error")
            }
        }
    }

    private static let validJson: String = """
    {
        "devicetypes" : [
            {
              "productFamily" : "iPhone",
              "bundlePath" : "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Library/Developer/CoreSimulator/Profiles/DeviceTypes/iPhone 4s.simdevicetype",
              "maxRuntimeVersion" : 655359,
              "maxRuntimeVersionString" : "9.255.255",
              "identifier" : "com.apple.CoreSimulator.SimDeviceType.iPhone-4s",
              "modelIdentifier" : "iPhone4,1",
              "minRuntimeVersionString" : "5.0.0",
              "minRuntimeVersion" : 327680,
              "name" : "iPhone 4s"
            },
            {
              "productFamily" : "iPhone",
              "bundlePath" : "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Library/Developer/CoreSimulator/Profiles/DeviceTypes/iPhone 5.simdevicetype",
              "maxRuntimeVersion" : 720895,
              "maxRuntimeVersionString" : "10.255.255",
              "identifier" : "com.apple.CoreSimulator.SimDeviceType.iPhone-5",
              "modelIdentifier" : "iPhone5,1",
              "minRuntimeVersionString" : "6.0.0",
              "minRuntimeVersion" : 393216,
              "name" : "iPhone 5"
            }
        ],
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
        ],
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
