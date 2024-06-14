//
//  ContentViewModel.swift
//  SimpleCleaner
//
//  Created by Tigran Hambardzumyan on 26.08.2023.
//

import Foundation
import Dependencies
import Combine

@MainActor
final class ContentViewModel: ObservableObject {
    private var cancellables = Set<AnyCancellable>()

    @Published private(set) var simulators: [Simulator] = []
    @Published private(set) var runtimes: [RuntimeEntity] = []
    @Published var selectedSimulators = Set<Simulator.ID>()
    @Published var selectedRuntimes = Set<RuntimeEntity.ID>()
    @Published private(set) var deleteDisabled = true
    @Published private(set) var deleteUnavailableDisabled = false

    @Dependency(\.simManager) var manager
    @Dependency(\.runtimesManager) var runtimesManager

    init() {
        $selectedSimulators
            .map { $0.isEmpty }
            .assign(to: \.deleteDisabled, on: self)
            .store(in: &cancellables)
    }

    func delete() {
        deleteDisabled = true
        Task {
            do {
                try await manager.delete(by: Array(selectedSimulators))
            } catch {
                print(error)
            }
            selectedSimulators = []
            load()
        }
    }

    func deleteUnavailable() {
        deleteUnavailableDisabled = true
        Task {
            do {
                try await manager.deleteUnavailable()
            } catch {
                print(error)
            }
            selectedSimulators = []
            load()
        }
    }

    func load() {
        Task {
            do {
                async let simulators = manager.list().devices.flatMap { os, devices in
                    devices.map {
                        Simulator(
                            id: $0.udid,
                            name: $0.name,
                            osVersion: String(os.split(separator: ".").last ?? ""),
                            storage: $0.dataPathSize,
                            available: $0.isAvailable,
                            state: $0.state)
                    }
                }

                async let runtimes = runtimesManager.list().runtimes.map {
                    RuntimeEntity(
                        identifier: $0.identifier,
                        name: $0.name,
                        version: $0.version,
                        buildVersion: $0.buildversion,
                        platform: $0.platform,
                        available: $0.isAvailable,
                        path: $0.bundlePath)
                }

                self.simulators = try await simulators.sorted()
                self.runtimes = try await runtimes

            } catch {
                print(error)
            }
        }
    }
}
