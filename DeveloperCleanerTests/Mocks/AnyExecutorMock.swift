//
//  AnyExecutorMock.swift
//  SimpleCleanerTests
//
//  Created by Tigran Hambardzumyan on 2022-10-25.
//

import Foundation

@testable import DeveloperCleaner

final class AnyExecutorMock: AnyExecutor, @unchecked Sendable {
    var output: String?
    var error: Error?
    var receivedUrl: URL?
    var receivedArguments: [String]?

    func run(_ url: URL, arguments: [String]) async throws -> String {
        receivedUrl = url
        receivedArguments = arguments

        if let error {
            throw error
        }

        return output ?? ""
    }
}
