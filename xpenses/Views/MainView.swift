// MainView 2.swift

import SwiftUI

struct MainView: View {
    @State private var tab: Tab = .default
    @State private var showPaywallView = false
    
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    
    var body: some View {
        TabView(selection: $tab) {
            WalletsView()
                .safeAreaInset(edge: .bottom) { SafeAreaInsetView() }
                .tag(Tab.wallets)
                .tabItem { Label("wallets", systemImage: "creditcard") }
            
            CategoriesView()
                .safeAreaInset(edge: .bottom) { SafeAreaInsetView() }
                .tag(Tab.categories)
                .tabItem { Label("categories", systemImage: "bookmark") }
            
            TransactionsView()
                .tag(Tab.transactions)
                .tabItem { Label("transactions", systemImage: "arrow.left.arrow.right") }
            
            AnalyticsView()
                .safeAreaInset(edge: .bottom) { SafeAreaInsetView() }
                .tag(Tab.analytics)
                .tabItem { Label("analytics", systemImage: "chart.xyaxis.line") }
            
            SettingsView()
                .safeAreaInset(edge: .bottom) { SafeAreaInsetView() }
                .tag(Tab.settings)
                .tabItem { Label("settings", systemImage: "gearshape") }
        }
        .onChange(of: tab) { previousTab, newTab in
            if newTab == .analytics, !isSubscribed {
                showPaywallView = true
                tab = previousTab
            }
        }
        .sheet(isPresented: $showPaywallView) {
            PaywallView()
                .presentationCornerRadius(30)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            guard !isSubscribed else { return }
            showPaywallView = true
        }
    }
}
