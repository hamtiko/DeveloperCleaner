//
//  SimulatorsFeature.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 20.06.24.
//

import Foundation
import ComposableArchitecture

@Reducer
struct SimulatorsFeature {
    @ObservableState
    struct State: Equatable {
        var selectedSimulators = Set<Simulator.ID>()
        var sortOrder: [KeyPathComparator<Simulator>] = [.init(\.name)]
        @Presents var confirmationDialog: ConfirmationDialogState<Action.ConfirmationDialog>?
        var simulators: [Simulator] = []
        var deleteDisabled: Bool {
            selectedSimulators.isEmpty
        }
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
                return .run { send in
                    let simulatorList = try await simManager.list()
                    let simulators = simulatorList.devices.flatMap { os, devices in
                        devices.map {
                            Simulator(
                                id: $0.udid,
                                name: $0.name,
                                osVersion: String(os.split(separator: ".").last ?? ""),
                                storage: $0.dataPathSize,
                                available: $0.isAvailable,
                                state: $0.state
                            )
                        }
                    }
                    await send(.simulatorsLoaded(simulators))
                }
            case .simulatorsLoaded(let simulators):
                state.simulators = simulators.sorted(using: state.sortOrder[0])
                return .none
            case .confirmationDialog(.presented(.delete)):
                return .run { [ids = state.selectedSimulators] send in
                    try await simManager.delete(by: Array(ids))
                    await send(.task)
                }
            case .confirmationDialog(.presented(.deleteUnavailable)):
                return .run { send in
                    try await simManager.deleteUnavailable()
                    await send(.task)
                }
            case .confirmationDialog(.presented(.erase)):
                return .run { [ids = state.selectedSimulators] send in
                    try await simManager.erase(by: Array(ids))
                    await send(.task)
                }
            case .confirmationDialog(.presented(.eraseAll)):
                return .run { send in
                    try await simManager.eraseAll()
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
