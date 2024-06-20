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
                            Simulator(id: $0.udid,
                                      name: $0.name,
                                      osVersion: String(os.split(separator: ".").last ?? ""),
                                      storage: $0.dataPathSize,
                                      available: $0.isAvailable,
                                      state: $0.state)
                        }
                    }
                    await send(.simulatorsLoaded(simulators))
                }
            case let .simulatorsLoaded(simulators):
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
                state.confirmationDialog = ConfirmationDialogState {
                    TextState("Are you sure?")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Cancel")
                    }
                    ButtonState(role: .destructive, action: .delete) {
                        TextState("Yes")
                    }
                }
                return .none
            case .deleteUnavailableTapped:
                state.confirmationDialog = ConfirmationDialogState {
                    TextState("Are you sure to delete all unavailable simulators?")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Cancel")
                    }
                    ButtonState(role: .destructive, action: .deleteUnavailable) {
                        TextState("Yes")
                    }
                }
                return .none
            case .eraseTapped:
                state.confirmationDialog = ConfirmationDialogState {
                    TextState("Are you sure to erase selected simulators?")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Cancel")
                    }
                    ButtonState(role: .destructive, action: .erase) {
                        TextState("Yes")
                    }
                }
                return .none
            case .eraseAllTapped:
                state.confirmationDialog = ConfirmationDialogState {
                    TextState("Are you sure to erase all simulators?")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Cancel")
                    }
                    ButtonState(role: .destructive, action: .eraseAll) {
                        TextState("Yes")
                    }
                }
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
}
