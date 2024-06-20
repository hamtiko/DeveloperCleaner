//
//  Simulator.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 20.06.24.
//

import Foundation

struct Simulator: Identifiable, Equatable {
    let id: String
    let name: String
    let osVersion: String
    let storage: Int64
    let available: Bool
    let state: String

    var availableState: String {
        available ? "Available" : "Unavailable"
    }
}
