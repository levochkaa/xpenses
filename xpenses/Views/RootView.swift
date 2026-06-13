// RootView.swift

import SwiftData
import SwiftUI

struct RootView: View {
    @AppStorage("firstLaunchViewShown", store: .shared) private var firstLaunchViewShown = false

    @State private var store: Store = .shared
    @State private var dataStore: DataStore = .shared
    @State private var rates: Rates = .shared
    private var initialized: Bool { store.initialized && dataStore.initialized && rates.initialized }
    private var animation: Animation { .smooth(duration: 0.35) }

    var body: some View {
        ZStack {
            Group {
                if firstLaunchViewShown {
                    if initialized {
                        MainView()
                    } else {
                        LaunchView()
                    }
                } else {
                    FirstLaunchView()
                }
            }
            .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .opacity))
        }
        .animation(animation, value: firstLaunchViewShown)
        .animation(animation, value: initialized)
        .task(priority: .high) { await ModelActor.shared.initialize() }
        .onAppear { firstLaunchViewShown = false }
    }
}

#Preview {
    RootView()
        .modelContainer(for: models, inMemory: true)
}
