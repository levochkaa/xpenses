// MainView 2.swift

import SwiftUI

struct MainView: View {
    @State private var tab: Tab = .default
    
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    
    var body: some View {
        TabView(selection: $tab) {
            WalletsView()
                .safeAreaInset(edge: .bottom) { SafeAreaInsetView() }
                .tag(Tab.wallets)
                .tabItem { Label("Wallets", systemImage: "creditcard") }
            
            CategoriesView()
                .safeAreaInset(edge: .bottom) { SafeAreaInsetView() }
                .tag(Tab.categories)
                .tabItem { Label("Categories", systemImage: "archivebox") }
            
            TransactionsView()
                .tag(Tab.transactions)
                .tabItem { Label("Transactions", systemImage: "arrow.left.arrow.right") }
            
            AnalyticsView()
                .safeAreaInset(edge: .bottom) { SafeAreaInsetView() }
                .tag(Tab.analytics)
                .tabItem { Label("Analytics", systemImage: "chart.xyaxis.line") }
            
            SettingsView()
                .safeAreaInset(edge: .bottom) { SafeAreaInsetView() }
                .tag(Tab.settings)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .onAppear {
            guard !isSubscribed, !DataStore.shared.example else { return }
            Navigation.shared.present(.paywall(hard: true, feature: .default))
        }
        .onChange(of: tab) { previousTab, newTab in
            if newTab == .analytics, !isSubscribed {
                Navigation.shared.present(.paywall(feature: .analytics))
                tab = previousTab
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            guard !isSubscribed else { return }
            Navigation.shared.present(.paywall(feature: .default))
        }
    }
}
