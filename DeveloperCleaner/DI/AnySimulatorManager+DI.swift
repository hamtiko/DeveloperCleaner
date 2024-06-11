//
//  AnySimulatorManager+DI.swift
//  SimpleCleaner
//
//  Created by Tigran Hambardzumyan on 26.08.2023.
//

import Foundation
import Dependencies

extension DependencyValues {
    var simManager: any AnySimulatorManager {
        get { self[AnySimulatorManagerKey.self] }
        set { self[AnySimulatorManagerKey.self] = newValue }
    }
}

private enum AnySimulatorManagerKey: DependencyKey {
    static var liveValue: any AnySimulatorManager = SimulatorManager()
}
