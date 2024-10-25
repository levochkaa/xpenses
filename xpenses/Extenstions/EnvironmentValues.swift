// EnvironmentValues.swift

import SwiftUI

extension EnvironmentValues {
    var modelActor: ModelActor { .shared }
    var safeAreaInsets: EdgeInsets { UIApplication.keyWindow?.safeAreaInsets.swiftUIInsets ?? .init() }
}
