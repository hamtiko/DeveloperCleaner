//
//  ContentView.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 11.06.24.
//

import SwiftUI
import ComposableArchitecture

enum AppTab: Hashable {
    case simulators
    case runtimes
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .simulators

    var body: some View {
        Group {
            switch selectedTab {
            case .simulators:
                SimulatorsView(
                    store: Store(initialState: SimulatorsFeature.State()) {
                        SimulatorsFeature()
                    }
                )
            case .runtimes:
                RuntimesView(
                    store: Store(initialState: RuntimesFeature.State()) {
                        RuntimesFeature()
                    }
                )
            }
        }
        .frame(minWidth: 900, minHeight: 600)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("", selection: $selectedTab) {
                    Text("Simulators").tag(AppTab.simulators)
                    Text("Runtimes").tag(AppTab.runtimes)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
        }
    }
}

#Preview {
    ContentView()
}
