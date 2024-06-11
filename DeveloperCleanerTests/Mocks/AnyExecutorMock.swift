//
//  AnyExecutorMock.swift
//  SimpleCleanerTests
//
//  Created by Tigran Hambardzumyan on 2022-10-25.
//

import Foundation

@testable import SimpleCleaner

class AnyExecutorMock: AnyExecutor {
    var output: String?
    var error: Error?
    var receivedUrl: URL?
    var receivedArguments: [String]?

    func run(_ url: URL, arguments: [String]) async throws -> String {
        receivedUrl = url
        receivedArguments = arguments

        if let output {
            return output
        }
        throw error!
    }
}

class AnyThrowableExecutorMock: AnyExecutor {
    
    var error: Error!

    func run(_ url: URL, arguments: [String]) async throws -> String {
        throw error
    }
}
