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
        var simulators: [Simulator] = []
        var deleteDisabled: Bool {
            selectedSimulators.isEmpty
        }
        var simulatorsPath = SimulatorsPath.default
        var isLoading = false
    }

    enum Action: BindableAction {
        case task
        case simulatorsLoaded([Simulator])
        case confirmationDialog(PresentationAction<ConfirmationDialog>)
        case deleteTapped
        case deleteUnavailableTapped
        case eraseTapped
        case eraseAllTapped
        case binding(BindingAction<State>)

        @CasePathable
        enum ConfirmationDialog {
            case delete
            case deleteUnavailable
            case erase
            case eraseAll
        }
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
            case .confirmationDialog(.presented(.delete)):
                state.isLoading = true
                return .run { [ids = state.selectedSimulators, path = state.simulatorsPath.path] send in
                    try await simManager.delete(by: Array(ids), path: path)
                    await send(.task)
                } catch: { _, send in
                    await send(.task)
                }
            case .confirmationDialog(.presented(.deleteUnavailable)):
                state.isLoading = true
                return .run { [path = state.simulatorsPath.path] send in
                    try await simManager.deleteUnavailable(path: path)
                    await send(.task)
                } catch: { _, send in
                    await send(.task)
                }
            case .confirmationDialog(.presented(.erase)):
                state.isLoading = true
                return .run { [ids = state.selectedSimulators, path = state.simulatorsPath.path] send in
                    try await simManager.erase(by: Array(ids), path: path)
                    await send(.task)
                } catch: { _, send in
                    await send(.task)
                }
            case .confirmationDialog(.presented(.eraseAll)):
                state.isLoading = true
                return .run { [path = state.simulatorsPath.path] send in
                    try await simManager.eraseAll(path: path)
                    await send(.task)
                } catch: { _, send in
                    await send(.task)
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
            }
        }
        .ifLet(\.$confirmationDialog, action: \.confirmationDialog)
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
