//
//  RuntimesView.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 20.06.24.
//

import SwiftUI
import ComposableArchitecture

struct RuntimesView: View {

    @Bindable var store: StoreOf<RuntimesFeature>

    var body: some View {
        ZStack {
            VStack {
                Table(of: RuntimeEntity.self, selection: $store.selectedRuntimes, sortOrder: $store.sortOrder) {
                    TableColumn("ID", value: \.id)
                    TableColumn("Name", value: \.name)
                    TableColumn("Version", value: \.version)
                    TableColumn("Build Version", value: \.buildVersion)
                    TableColumn("Platform", value: \.platform)
                    TableColumn("Storage", value: \.storage) {
                        Text($0.storage, format: .byteCount(style: .file, allowedUnits: [.kb, .mb, .gb]))
                    }
                    TableColumn("Kind", value: \.kind)
                    TableColumn("Last Used") {
                        if let lastUsed = $0.lastUsed {
                            Text(lastUsed, format: .dateTime)
                        } else {
                            Text("Never")
                        }
                    }
                    TableColumn("Signature State", value: \.signatureState)
                } rows: {
                    ForEach(store.runtimes) { runtime in
                        TableRow(runtime)
                    }
                }
                HStack {
                    Button(action: { store.send(.deleteTapped) }) {
                        Text("Delete")
                    }
                    .disabled(store.deleteDisabled)
                    Button(role: .destructive, action: { store.send(.deleteAllTapped) }) {
                        Text("Delete All")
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
