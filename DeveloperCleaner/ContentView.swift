//
//  ContentView.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 11.06.24.
//

import SwiftUI

struct Simulator: Identifiable, Comparable {
    static func < (lhs: Simulator, rhs: Simulator) -> Bool {
        lhs.name < rhs.name
    }

    let id: String
    let name: String
    let osVersion: String
    let storage: Int
    let available: Bool
    let state: String
}

struct RuntimeEntity: Identifiable {
    var id: String { identifier + buildVersion }

    let identifier: String
    let name: String
    let version: String
    let buildVersion: String
    let platform: String
    let available: Bool
    let path: String
}

struct ContentView: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        TabView {
            VStack {
                Table(of: Simulator.self, selection: $viewModel.selectedSimulators) {
                    TableColumn("ID", value: \.id)
                    TableColumn("Name", value: \.name)
                    TableColumn("OS Version", value: \.osVersion)
                    TableColumn("Storage") {
                        Text(Int64($0.storage), format: .byteCount(style: .file, allowedUnits: [.kb, .mb, .gb]))
                    }
                    TableColumn("Available") {
                        Text($0.available ? "Yes" : "No")
                    }
                    TableColumn("State", value: \.state)
                } rows: {
                    ForEach(viewModel.simulators) { simulator in
                        TableRow(simulator)
                    }
                }
                HStack {
                    Button(action: { viewModel.delete() }) {
                        Text("Delete")
                    }
                    .disabled(viewModel.deleteDisabled)
                    Button(action: { viewModel.deleteUnavailable() }) {
                        Text("Delete Unavailable")
                    }
                    .disabled(viewModel.deleteUnavailableDisabled)
                }
            }
            .tabItem { Text("Simulators") }

            VStack {
                Table(of: RuntimeEntity.self, selection: $viewModel.selectedRuntimes) {
                    TableColumn("ID", value: \.identifier)
                    TableColumn("Name", value: \.name)
                    TableColumn("Version", value: \.version)
                    TableColumn("Build Version", value: \.buildVersion)
                    TableColumn("Platform", value: \.platform)
                    TableColumn("Available") {
                        Text($0.available ? "Yes" : "No")
                    }
                    TableColumn("Path", value: \.path)
                } rows: {
                    ForEach(viewModel.runtimes) { runtime in
                        TableRow(runtime)
                    }
                }
                //                HStack {
                //                    Button(action: { viewModel.delete() }) {
                //                        Text("Delete")
                //                    }
                //                    .disabled(viewModel.deleteDisabled)
                //                    Button(action: { viewModel.deleteUnavailable() }) {
                //                        Text("Delete Unavailable")
                //                    }
                //                    .disabled(viewModel.deleteUnavailableDisabled)
                //                }
            }
            .tabItem { Text("Runtimes") }
        }
        .padding()
        .onAppear {
            viewModel.load()
        }
    }
}

#Preview {
    ContentView(viewModel: ContentViewModel())
}
