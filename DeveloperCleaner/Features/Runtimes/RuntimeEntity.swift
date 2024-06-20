//
//  RuntimeEntity.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 20.06.24.
//

import Foundation

struct RuntimeEntity: Identifiable, Equatable {
    let id: String
    let name: String
    let version: String
    let buildVersion: String
    let platform: String
    let storage: Int64
    let kind: String
    let lastUsed: Date?
    let signatureState: String
}
