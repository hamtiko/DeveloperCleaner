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
        @Presents var alert: AlertState<Action.Alert>?
        var runtimes: [RuntimeEntity] = []
        var deleteDisabled: Bool {
            selectedRuntimes.isEmpty
        }
        var isLoading = false

        var maxStorage: Int64 {
            runtimes.map(\.storage).max() ?? 0
        }

        var totalStorage: Int64 {
            runtimes.reduce(0) { $0 + $1.storage }
        }

        var selectedStorage: Int64 {
            runtimes.filter { selectedRuntimes.contains($0.id) }.reduce(0) { $0 + $1.storage }
        }

        var totalLabel: String {
            ByteCountFormatter.string(fromByteCount: totalStorage, countStyle: .file)
        }

        var selectedLabel: String {
            ByteCountFormatter.string(fromByteCount: selectedStorage, countStyle: .file)
        }

        var areAllSelected: Bool {
            !runtimes.isEmpty && selectedRuntimes.count == runtimes.count
        }

        var unusedRuntimeIDs: Set<String> {
            let now = Date()
            let sixMonths: TimeInterval = 60 * 60 * 24 * 180

            return Set(
                runtimes.filter {
                    guard let last = $0.lastUsed else { return true }
                    return now.timeIntervalSince(last) > sixMonths
                }
                .map(\.id)
            )
        }

        var betaRuntimeIDs: Set<String> {
            Set(runtimes.filter { $0.version.lowercased().contains("beta") }.map(\.id))
        }

        var diskImageRuntimeIDs: Set<String> {
            Set(runtimes.filter { $0.kind.lowercased().contains("disk image") }.map(\.id))
        }

        var unusedCount: Int { unusedRuntimeIDs.count }
        var betaCount: Int { betaRuntimeIDs.count }
        var diskImageCount: Int { diskImageRuntimeIDs.count }

        var isUnusedChipActive: Bool {
            let ids = unusedRuntimeIDs
            return !ids.isEmpty && ids.isSubset(of: selectedRuntimes)
        }

        var isBetaChipActive: Bool {
            let ids = betaRuntimeIDs
            return !ids.isEmpty && ids.isSubset(of: selectedRuntimes)
        }

        var isDiskImageChipActive: Bool {
            let ids = diskImageRuntimeIDs
            return !ids.isEmpty && ids.isSubset(of: selectedRuntimes)
        }

        struct VersionBreakdownItem: Equatable {
            let os: String
            let storage: Int64
            let pct: Double
            var label: String {
                ByteCountFormatter.string(fromByteCount: storage, countStyle: .file)
            }
        }

        var versionBreakdown: [VersionBreakdownItem] {
            let groups = Dictionary(
                grouping: runtimes,
                by: { runtime -> String in
                    let majorVersion =
                        runtime.version.split(separator: ".").first.map(String.init)
                        ?? runtime.version
                    let lowercasedName = runtime.name.lowercased()
                    let platformName: String
                    if lowercasedName.contains("xr") {
                        platformName = "xrOS"
                    } else if lowercasedName.contains("watch") {
                        platformName = "watchOS"
                    } else if lowercasedName.contains("tv") {
                        platformName = "tvOS"
                    } else {
                        platformName = "iOS"
                    }
                    return "\(platformName) \(majorVersion)"
                }
            )
            .mapValues { $0.reduce(Int64(0)) { $0 + $1.storage } }
            let sorted = groups.sorted { $0.value > $1.value }
            let max = sorted.first?.value ?? 0
            guard max > 0 else { return [] }
            return sorted.prefix(5).map { key, value in
                VersionBreakdownItem(
                    os: key,
                    storage: value,
                    pct: Swift.max(4, Double(value) / Double(max) * 100)
                )
            }
        }
    }

    enum Action: BindableAction {
        case task
        case runtimesLoaded([RuntimeEntity])
        case operationFailed(String)
        case confirmationDialog(PresentationAction<ConfirmationDialog>)
        case alert(PresentationAction<Alert>)
        case deleteTapped
        case deleteAllTapped
        case toggleSelection(String)
        case toggleSelectAll
        case quickSelectUnused
        case quickSelectBeta
        case quickSelectDiskImage
        case binding(BindingAction<State>)

        @CasePathable
        enum ConfirmationDialog {
            case deleteTapped
            case deleteAllTapped
        }

        @CasePathable
        enum Alert: Equatable {}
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
                } catch: { _, send in
                    await send(.runtimesLoaded([]))
                }
            case .runtimesLoaded(let runtimes):
                state.runtimes = runtimes.sorted(using: state.sortOrder[0])
                state.isLoading = false
                return .none
            case .operationFailed(let message):
                state.isLoading = false
                state.alert = Self.failureAlert(message: message)
                // Reload so the list reflects the actual state after the
                // (possibly partial) operation.
                return .run { send in
                    await send(.task)
                }
            case .confirmationDialog(.presented(.deleteTapped)):
                state.isLoading = true
                return .run { [ids = state.selectedRuntimes] send in
                    try await runtimesManager.delete(by: Array(ids))
                    await send(.task)
                } catch: { error, send in
                    await send(.operationFailed(error.localizedDescription))
                }
            case .confirmationDialog(.presented(.deleteAllTapped)):
                state.isLoading = true
                return .run { send in
                    try await runtimesManager.deleteAll()
                    await send(.task)
                } catch: { error, send in
                    await send(.operationFailed(error.localizedDescription))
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
                    TextState("Are you sure you want to delete all runtimes?")
                } actions: {
                    ButtonState(role: .cancel) {
                        TextState("Cancel")
                    }
                    ButtonState(role: .destructive, action: .deleteAllTapped) {
                        TextState("Yes")
                    }
                }
                return .none
            case .toggleSelection(let id):
                if state.selectedRuntimes.contains(id) {
                    state.selectedRuntimes.remove(id)
                } else {
                    state.selectedRuntimes.insert(id)
                }
                return .none
            case .toggleSelectAll:
                if state.areAllSelected {
                    state.selectedRuntimes.removeAll()
                } else {
                    state.selectedRuntimes = Set(state.runtimes.map(\.id))
                }
                return .none
            case .quickSelectUnused:
                let ids = state.unusedRuntimeIDs
                if ids.isSubset(of: state.selectedRuntimes) {
                    state.selectedRuntimes.subtract(ids)
                } else {
                    state.selectedRuntimes.formUnion(ids)
                }
                return .none
            case .quickSelectBeta:
                let ids = state.betaRuntimeIDs
                if ids.isSubset(of: state.selectedRuntimes) {
                    state.selectedRuntimes.subtract(ids)
                } else {
                    state.selectedRuntimes.formUnion(ids)
                }
                return .none
            case .quickSelectDiskImage:
                let ids = state.diskImageRuntimeIDs
                if ids.isSubset(of: state.selectedRuntimes) {
                    state.selectedRuntimes.subtract(ids)
                } else {
                    state.selectedRuntimes.formUnion(ids)
                }
                return .none
            case .binding(\.sortOrder):
                state.runtimes = state.runtimes.sorted(using: state.sortOrder[0])
                return .none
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
}
