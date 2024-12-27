//
//  SimulatorsView.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 20.06.24.
//

import SwiftUI
import ComposableArchitecture

struct SimulatorsView: View {

    @Bindable var store: StoreOf<SimulatorsFeature>

    var body: some View {
        ZStack {
            VStack {
                HStack {
                    Picker("Path", selection: $store.simulatorsPath) {
                        ForEach(SimulatorsPath.allCases) { path in
                            Text(path.title).tag(path)
                        }
                    }
                    .frame(maxWidth: 200)
                    Spacer()
                }
                Table(of: Simulator.self, selection: $store.selectedSimulators, sortOrder: $store.sortOrder) {
                    TableColumn("ID", value: \.id)
                    TableColumn("Name", value: \.name)
                    TableColumn("OS Version", value: \.osVersion)
                    TableColumn("Storage", value: \.storage) {
                        Text($0.storage, format: .byteCount(style: .file, allowedUnits: [.kb, .mb, .gb]))
                    }
                    TableColumn("Available", value: \.availableState)
                    TableColumn("State", value: \.state)
                } rows: {
                    ForEach(store.simulators) { simulator in
                        TableRow(simulator)
                    }
                }
                HStack {
                    Button(action: { store.send(.deleteTapped) }) {
                        Text("Delete")
                    }
                    .disabled(store.deleteDisabled)
                    Button(role: .destructive, action: { store.send(.eraseTapped) }) {
                        Text("Erase")
                    }
                    .disabled(store.deleteDisabled)
                    Button(role: .destructive, action: { store.send(.deleteUnavailableTapped) }) {
                        Text("Delete Unavailable")
                    }
                    Button(role: .destructive, action: { store.send(.eraseAllTapped) }) {
                        Text("Erase All")
                    }
                }
                .confirmationDialog($store.scope(state: \.confirmationDialog, action: \.confirmationDialog))
                .task {
                    store.send(.task)
                }
            }
            .disabled(store.isLoading)
            if store.isLoading {
                VStack {
                    ProgressView()
                    Text("Loading...")
                }
            }
        }
    }
}

#Preview {
    SimulatorsView(
        store: Store(initialState: SimulatorsFeature.State()) {
            SimulatorsFeature()
        }
    )
}
