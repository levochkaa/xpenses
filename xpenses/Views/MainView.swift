// MainView 2.swift

import SwiftUI

struct MainView: View {
    @AppStorage("onboardingPaywallShown", store: .shared) private var onboardingPaywallShown = false
    @State private var tab: Tab = .default
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    @Environment(\.safeAreaInsets) private var safeAreaInsets

    var body: some View {
        TabView(selection: $tab) {
            WalletsView()
                .tag(Tab.wallets)
                .tabItem { Label("Wallets", systemImage: "creditcard") }

            TransactionsView()
                .tag(Tab.transactions)
                .tabItem { Label("Transactions", systemImage: "arrow.left.arrow.right") }

            AnalyticsView()
                .tag(Tab.analytics)
                .tabItem { Label("Analytics", systemImage: "chart.xyaxis.line") }

            SettingsView()
                .tag(Tab.settings)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                Navigation.shared.present(.transaction(transaction: nil))
            } label: {
                Image(systemName: "plus.circle.fill")
                    .resizable()
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(Color.white, Color.accentColor)
                    .frame(width: 40, height: 40)
                    .padding(.bottom, 5)
            }
            .frame(maxWidth: .infinity, alignment: .bottomTrailing)
        }
        .overlay {
            if !onboardingPaywallShown {
                PaywallView()
            }
        }
    }
}
