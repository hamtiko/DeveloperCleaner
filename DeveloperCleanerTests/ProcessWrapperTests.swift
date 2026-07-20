//
//  ProcessWrapperTests.swift
//  DeveloperCleanerTests
//
//  Created by Tigran Hambardzumyan on 20.07.26.
//

import Foundation
import Testing

@testable import DeveloperCleaner

@MainActor
struct ProcessWrapperTests {

    private let sut = ProcessWrapper()
    private let zsh = URL(fileURLWithPath: "/bin/zsh")

    @Test func returnsStdoutOnSuccess() async throws {
        let output = try await sut.run(zsh, arguments: ["-c", "printf 'hello world'"])

        #expect(output == "hello world")
    }

    @Test func throwsProcessExecutionErrorOnNonZeroExit() async throws {
        await #expect(throws: ProcessExecutionError.self) {
            try await sut.run(zsh, arguments: ["-c", "exit 3"])
        }
    }

    @Test func nonZeroExitCapturesStatusAndStderr() async throws {
        do {
            _ = try await sut.run(zsh, arguments: ["-c", "printf 'boom' >&2; exit 7"])
            Issue.record("Expected a ProcessExecutionError to be thrown")
        } catch let error as ProcessExecutionError {
            #expect(error.terminationStatus == 7)
            #expect(error.standardError == "boom")
        }
    }

    @Test func stdoutIsStillCapturedWhenProcessFails() async throws {
        do {
            _ = try await sut.run(zsh, arguments: ["-c", "printf 'out'; printf 'err' >&2; exit 1"])
            Issue.record("Expected a ProcessExecutionError to be thrown")
        } catch let error as ProcessExecutionError {
            #expect(error.terminationStatus == 1)
            #expect(error.standardOutput == "out")
            #expect(error.standardError == "err")
        }
    }

    @Test func errorDescriptionPrefersStderrText() {
        let error = ProcessExecutionError(
            terminationStatus: 164,
            standardError: "  Unable to delete the device because it is booted.\n",
            standardOutput: ""
        )

        #expect(error.errorDescription == "Unable to delete the device because it is booted.")
    }

    @Test func errorDescriptionFallsBackToExitCodeWhenStderrEmpty() {
        let error = ProcessExecutionError(
            terminationStatus: 42,
            standardError: "   \n",
            standardOutput: ""
        )

        #expect(error.errorDescription == "The command failed with exit code 42.")
    }
}
