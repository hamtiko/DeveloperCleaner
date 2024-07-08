//
//  ContentView.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 11.06.24.
//

import SwiftUI
import ComposableArchitecture

struct ContentView: View {
    var body: some View {
        TabView {
            SimulatorsView(
                store: Store(initialState: SimulatorsFeature.State()) {
                    SimulatorsFeature()
                }
            )
            .tabItem { Text("Simulators") }

            RuntimesView(
                store: Store(initialState: RuntimesFeature.State()) {
                    RuntimesFeature()
                }
            )
            .tabItem { Text("Runtimes") }
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
