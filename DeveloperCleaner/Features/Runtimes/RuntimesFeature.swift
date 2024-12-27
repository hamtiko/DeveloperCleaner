//
//  RuntimesFeature.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 20.06.24.
//

import Foundation
import ComposableArchitecture

@Reducer
struct RuntimesFeature {
    @ObservableState
    struct State: Equatable {
        var selectedRuntimes = Set<RuntimeEntity.ID>()
        var sortOrder: [KeyPathComparator<RuntimeEntity>] = [.init(\.storage, order: .reverse)]
        @Presents var confirmationDialog: ConfirmationDialogState<Action.ConfirmationDialog>?
        var runtimes: [RuntimeEntity] = []
        var deleteDisabled: Bool {
            selectedRuntimes.isEmpty
        }
        var isLoading = false
    }

    enum Action: BindableAction {
        case task
        case runtimesLoaded([RuntimeEntity])
        case confirmationDialog(PresentationAction<ConfirmationDialog>)
        case deleteTapped
        case deleteAllTapped
        case binding(BindingAction<State>)

        @CasePathable
        enum ConfirmationDialog {
            case deleteTapped
            case deleteAllTapped
        }
    }

    @Dependency(\.runtimesManager) var runtimesManager
    @Dependency(\.sdkMapping) var sdkMapping

    var body: some Reducer<State, Action> {
        BindingReducer()

        Reduce { state, action in
            switch action {
            case .task:
                state.isLoading = true
                return .run { send in
                    let runtimesList = try await runtimesManager.list()
                    let runtimes = await runtimesList.asyncMap {
                        let versionSuffix = await sdkMapping.suffix(for: $0.build)
                        return RuntimeEntity(
                            id: $0.identifier,
                            name: $0.platformIdentifier.replacingOccurrences(of: "com.apple.platform.", with: ""),
                            version: $0.version.appending(" " + versionSuffix),
                            buildVersion: $0.build,
                            platform: $0.platformIdentifier,
                            storage: $0.sizeBytes,
                            kind: $0.kind,
                            lastUsed: $0.lastUsedAt,
                            signatureState: $0.signatureState
                        )
                    }
                    await send(.runtimesLoaded(runtimes))
                }
            case .runtimesLoaded(let runtimes):
                state.runtimes = runtimes.sorted(using: state.sortOrder[0])
                state.isLoading = false
                return .none
            case .confirmationDialog(.presented(.deleteTapped)):
                state.isLoading = true
                return .run { [ids = state.selectedRuntimes] send in
                    try await runtimesManager.delete(by: Array(ids))
                    await send(.task)
                }
            case .confirmationDialog(.presented(.deleteAllTapped)):
                state.isLoading = true
                return .run { send in
                    try await runtimesManager.deleteAll()
                    await send(.task)
                }
            case .deleteTapped:
                state.confirmationDialog = ConfirmationDialogState {
                    TextState("Are you sure?")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Cancel")
                    }
                    ButtonState(role: .destructive, action: .deleteTapped) {
                        TextState("Yes")
                    }
                }
                return .none
            case .deleteAllTapped:
                state.confirmationDialog = ConfirmationDialogState {
                    TextState("Are you sure to delete all unavailable simulators?")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Cancel")
                    }
                    ButtonState(role: .destructive, action: .deleteAllTapped) {
                        TextState("Yes")
                    }
                }
                return .none
            case .binding(\.sortOrder):
                state.runtimes = state.runtimes.sorted(using: state.sortOrder[0])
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
