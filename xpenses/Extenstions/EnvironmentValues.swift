// EnvironmentValues.swift

import SwiftUI

extension EnvironmentValues {
    var modelActor: ModelActor { .shared }
    @MainActor var dataStore: DataStore { .shared }
    var usdRates: [String: Double] { Rates.shared.usdRates }
}
