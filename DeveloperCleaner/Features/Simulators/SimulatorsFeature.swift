//
//  SimulatorsFeature.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 20.06.24.
//

import Foundation
import ComposableArchitecture

enum SimulatorsPath: String, CaseIterable, Identifiable {
    case `default`
    case playGround
    case previews
    case ibSupport
    case test
    case rtSupport

    var id: Self { self }

    var title: String {
        switch self {
        case .default: "Default"
        case .playGround: "Playground"
        case .previews: "Previews"
        case .ibSupport: "IB Support"
        case .test: "Test"
        case .rtSupport: "RT Support"
        }
    }

    var path: String? {
        switch self {
        case .default: nil
        // ~/Library/Developer/XCPGDevices
        case .playGround: "playgrounds"
        // ~/Library/Developer/Xcode/UserData/Previews/Simulator Devices
        case .previews: "previews"
        // ~/Library/Developer/XCTestDevices
        case .test: "test"
        // ~/Library/Developer/Xcode/UserData/IB\\ Support/Simulator\\ Devices"
        case .ibSupport: "interfacebuilder"
        case .rtSupport: "~/Library/Developer/Xcode/UserData/RT\\ Support/Simulator\\ Devices"
        }
    }
}

@Reducer
struct SimulatorsFeature {
    @ObservableState
    struct State: Equatable {
        var selectedSimulators = Set<Simulator.ID>()
        var sortOrder: [KeyPathComparator<Simulator>] = [.init(\.storage, order: .reverse)]
        @Presents var confirmationDialog: ConfirmationDialogState<Action.ConfirmationDialog>?
        @Presents var alert: AlertState<Action.Alert>?
        var simulators: [Simulator] = []
        var deleteDisabled: Bool {
            selectedSimulators.isEmpty
        }
        var simulatorsPath = SimulatorsPath.default
        var isLoading = false

        var maxStorage: Int64 {
            simulators.map(\.storage).max() ?? 0
        }

        var totalStorage: Int64 {
            simulators.reduce(0) { $0 + $1.storage }
        }

        var selectedStorage: Int64 {
            simulators.filter { selectedSimulators.contains($0.id) }.reduce(0) { $0 + $1.storage }
        }

        var totalLabel: String {
            ByteCountFormatter.string(fromByteCount: totalStorage, countStyle: .file)
        }

        var selectedLabel: String {
            ByteCountFormatter.string(fromByteCount: selectedStorage, countStyle: .file)
        }

        var unavailableCount: Int {
            simulators.filter { !$0.available }.count
        }

        var tinyCount: Int {
            simulators.filter { $0.storage < 100 * 1024 * 1024 }.count
        }

        var iOS17Count: Int {
            simulators.filter { $0.osVersion.hasPrefix("17") }.count
        }

        var isUnavailableChipActive: Bool {
            let ids = Set(simulators.filter { !$0.available }.map(\.id))
            return !ids.isEmpty && ids.isSubset(of: selectedSimulators)
        }

        var isTinyChipActive: Bool {
            let ids = Set(simulators.filter { $0.storage < 100 * 1024 * 1024 }.map(\.id))
            return !ids.isEmpty && ids.isSubset(of: selectedSimulators)
        }

        var isiOS17ChipActive: Bool {
            let ids = Set(simulators.filter { $0.osVersion.hasPrefix("17") }.map(\.id))
            return !ids.isEmpty && ids.isSubset(of: selectedSimulators)
        }

        var areAllSelected: Bool {
            !simulators.isEmpty && selectedSimulators.count == simulators.count
        }

        struct OSBreakdownItem: Equatable {
            let os: String
            let storage: Int64
            let pct: Double
            var label: String {
                ByteCountFormatter.string(fromByteCount: storage, countStyle: .file)
            }
        }

        var osBreakdown: [OSBreakdownItem] {
            let groups = Dictionary(grouping: simulators, by: { "iOS \($0.osVersion)" })
                .mapValues { $0.reduce(Int64(0)) { $0 + $1.storage } }
            let sorted = groups.sorted { $0.value > $1.value }
            let max = sorted.first?.value ?? 0
            guard max > 0 else { return [] }
            return sorted.prefix(5).map { key, value in
                OSBreakdownItem(
                    os: key,
                    storage: value,
                    pct: Swift.max(4, Double(value) / Double(max) * 100)
                )
            }
        }
    }

    enum Action: BindableAction {
        case task
        case simulatorsLoaded([Simulator])
        case operationFailed(String)
        case confirmationDialog(PresentationAction<ConfirmationDialog>)
        case alert(PresentationAction<Alert>)
        case deleteTapped
        case deleteUnavailableTapped
        case eraseTapped
        case eraseAllTapped
        case toggleSelection(String)
        case toggleSelectAll
        case quickSelectUnavailable
        case quickSelectTiny
        case quickSelectiOS17
        case binding(BindingAction<State>)

        @CasePathable
        enum ConfirmationDialog {
            case delete
            case deleteUnavailable
            case erase
            case eraseAll
        }

        @CasePathable
        enum Alert: Equatable {}
    }

    @Dependency(\.simManager) var simManager

    var body: some Reducer<State, Action> {
        BindingReducer()

        Reduce { state, action in
            switch action {
            case .task:
                state.isLoading = true
                return .run { [path = state.simulatorsPath.path] send in
                    let simulatorList = try await simManager.list(path: path)
                    let simulators = simulatorList.devices.flatMap { os, devices in
                        devices.map {
                            Simulator(
                                id: $0.udid,
                                name: $0.name,
                                osVersion: String(os.split(separator: ".").last ?? ""),
                                storage: $0.dataPathSize ?? 0,
                                available: $0.isAvailable,
                                state: $0.state
                            )
                        }
                    }
                    await send(.simulatorsLoaded(simulators))
                } catch: { _, send in
                    await send(.simulatorsLoaded([]))
                }
            case .simulatorsLoaded(let simulators):
                state.simulators = simulators.sorted(using: state.sortOrder[0])
                state.isLoading = false
                return .none
            case .operationFailed(let message):
                state.isLoading = false
                state.alert = Self.failureAlert(message: message)
                // Reload so the list reflects the actual on-disk state after the
                // (possibly partial) operation.
                return .run { send in
                    await send(.task)
                }
            case .confirmationDialog(.presented(.delete)):
                state.isLoading = true
                return .run { [ids = state.selectedSimulators, path = state.simulatorsPath.path] send in
                    try await simManager.delete(by: Array(ids), path: path)
                    await send(.task)
                } catch: { error, send in
                    await send(.operationFailed(error.localizedDescription))
                }
            case .confirmationDialog(.presented(.deleteUnavailable)):
                state.isLoading = true
                return .run { [path = state.simulatorsPath.path] send in
                    try await simManager.deleteUnavailable(path: path)
                    await send(.task)
                } catch: { error, send in
                    await send(.operationFailed(error.localizedDescription))
                }
            case .confirmationDialog(.presented(.erase)):
                state.isLoading = true
                return .run { [ids = state.selectedSimulators, path = state.simulatorsPath.path] send in
                    try await simManager.erase(by: Array(ids), path: path)
                    await send(.task)
                } catch: { error, send in
                    await send(.operationFailed(error.localizedDescription))
                }
            case .confirmationDialog(.presented(.eraseAll)):
                state.isLoading = true
                return .run { [path = state.simulatorsPath.path] send in
                    try await simManager.eraseAll(path: path)
                    await send(.task)
                } catch: { error, send in
                    await send(.operationFailed(error.localizedDescription))
                }
            case .deleteTapped:
                state.confirmationDialog = confirmationDialogState(with: "Are you sure?", and: .delete)
                return .none
            case .deleteUnavailableTapped:
                state.confirmationDialog =
                    confirmationDialogState(
                        with: "Are you sure to delete all unavailable simulators?",
                        and: .deleteUnavailable
                    )
                return .none
            case .eraseTapped:
                state.confirmationDialog =
                    confirmationDialogState(
                        with: "Are you sure to erase selected simulators?",
                        and: .erase
                    )
                return .none
            case .eraseAllTapped:
                state.confirmationDialog = confirmationDialogState(
                    with: "Are you sure to erase all simulators?",
                    and: .eraseAll
                )
                return .none
            case .toggleSelection(let id):
                if state.selectedSimulators.contains(id) {
                    state.selectedSimulators.remove(id)
                } else {
                    state.selectedSimulators.insert(id)
                }
                return .none
            case .toggleSelectAll:
                if state.areAllSelected {
                    state.selectedSimulators.removeAll()
                } else {
                    state.selectedSimulators = Set(state.simulators.map(\.id))
                }
                return .none
            case .quickSelectUnavailable:
                let ids = Set(state.simulators.filter { !$0.available }.map(\.id))
                if ids.isSubset(of: state.selectedSimulators) {
                    state.selectedSimulators.subtract(ids)
                } else {
                    state.selectedSimulators.formUnion(ids)
                }
                return .none
            case .quickSelectTiny:
                let ids = Set(state.simulators.filter { $0.storage < 100 * 1024 * 1024 }.map(\.id))
                if ids.isSubset(of: state.selectedSimulators) {
                    state.selectedSimulators.subtract(ids)
                } else {
                    state.selectedSimulators.formUnion(ids)
                }
                return .none
            case .quickSelectiOS17:
                let ids = Set(state.simulators.filter { $0.osVersion.hasPrefix("17") }.map(\.id))
                if ids.isSubset(of: state.selectedSimulators) {
                    state.selectedSimulators.subtract(ids)
                } else {
                    state.selectedSimulators.formUnion(ids)
                }
                return .none
            case .binding(\.sortOrder):
                state.simulators = state.simulators.sorted(using: state.sortOrder[0])
                return .none
            case .binding(\.simulatorsPath):
                return .run { send in
                    await send(.task)
                }
            case .binding:
                return .none
            case .confirmationDialog:
                return .none
            case .alert:
                return .none
            }
        }
        .ifLet(\.$confirmationDialog, action: \.confirmationDialog)
        .ifLet(\.$alert, action: \.alert)
    }

    private static func failureAlert(message: String) -> AlertState<Action.Alert> {
        AlertState {
            TextState("Operation Failed")
        } actions: {
            ButtonState(role: .cancel) {
                TextState("OK")
            }
        } message: {
            TextState(message)
        }
    }

    private func confirmationDialogState(
        with message: String,
        and action: Action.ConfirmationDialog
    ) -> ConfirmationDialogState<Action.ConfirmationDialog> {
        ConfirmationDialogState {
            TextState(message)
        } actions: {
            ButtonState(role: .cancel) {
                TextState("Cancel")
            }
            ButtonState(role: .destructive, action: action) {
                TextState("Yes")
            }
        }
    }
}
