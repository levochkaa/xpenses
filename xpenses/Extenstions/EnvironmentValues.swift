// EnvironmentValues.swift

import SwiftUI

extension EnvironmentValues {
    var modelActor: ModelActor { .shared }
    @MainActor var dataStore: DataStore { .shared }
    var rates: Rates { .shared }
    var usdRates: [String: Double] { rates.usdRates }
    var store: Store { .shared }
    var isSubscribed: Bool { store.isSubscribed }
    var safeAreaInsets: EdgeInsets { UIApplication.keyWindow?.safeAreaInsets.swiftUIInsets ?? .init() }
}
