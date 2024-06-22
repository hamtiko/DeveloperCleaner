//
//  DependencyValues.swift
//  SimpleCleaner
//
//  Created by Tigran Hambardzumyan on 2022-10-25.
//

import Foundation
import Dependencies

extension DependencyValues {
    var executor: any AnyExecutor {
        get { self[AnyExecutorKey.self] }
        set { self[AnyExecutorKey.self] = newValue }
    }
}

private enum AnyExecutorKey: DependencyKey {
    static let liveValue: any AnyExecutor = ProcessWrapper()
}
