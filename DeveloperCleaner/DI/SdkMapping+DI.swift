//
//  SdkMapping+DI.swift
//  DeveloperCleaner
//
//  Created by Tigran Hambardzumyan on 16.12.2024.
//

import Foundation
import Dependencies

extension DependencyValues {
    var sdkMapping: SdkMapping {
        get { self[SdkMappingKey.self] }
        set { self[SdkMappingKey.self] = newValue }
    }
}

private enum SdkMappingKey: DependencyKey {
    static let liveValue = SdkMapping()
}
