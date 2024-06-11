//
//  DeveloperCleanerApp.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 11.06.24.
//

import SwiftUI

@main
struct DeveloperCleanerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: ContentViewModel())
        }
    }
}
