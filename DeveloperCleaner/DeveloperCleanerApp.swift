//
//  DeveloperCleanerApp.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 11.06.24.
//

import SwiftUI
import ComposableArchitecture

@main
struct DeveloperCleanerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowToolbarStyle(.unified)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
