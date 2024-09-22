// EnvironmentValues.swift

import SwiftUI

extension EnvironmentValues {
    var modelActor: ModelActor { .shared }
    @MainActor var dataStore: DataStore { .shared }
}
