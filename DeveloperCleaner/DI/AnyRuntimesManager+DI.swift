//
//  AnyRuntimesManager+DI.swift
//  SimpleCleaner
//
//  Created by Tigran Hambardzumyan on 14.09.2023.
//

import Foundation
import Dependencies

extension DependencyValues {
    var runtimesManager: any AnyRuntimesManager {
        get { self[AnyRuntimesManagerKey.self] }
        set { self[AnyRuntimesManagerKey.self] = newValue }
    }
}

private enum AnyRuntimesManagerKey: DependencyKey {
    static let liveValue: any AnyRuntimesManager = RuntimesManager()
}
