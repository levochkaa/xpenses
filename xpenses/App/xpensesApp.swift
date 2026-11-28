// xpensesApp.swift

import AppIntents
import SwiftData
import SwiftUI

@main struct xpensesApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(Persistence.container)
    }

    init() {
        Store.shared.start()
        CloudSync.shared.start()
        XpensesShortcuts.updateAppShortcutParameters()
    }
}
