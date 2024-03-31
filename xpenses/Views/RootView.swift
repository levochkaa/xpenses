// RootView.swift

import SwiftUI
import SwiftData

struct RootView: View {
//    @State private var selectedTab: Tab = .transactions

    var body: some View {
        TransactionsView()
//        TabView(selection: $selectedTab) {
//            WalletsView()
//                .tabItem { Label("wallets", systemImage: "creditcard") }
//                .tag(Tab.wallets)
//            
//            TransactionsView()
//                .tabItem { Label("transactions", systemImage: "arrow.left.arrow.right") }
//                .tag(Tab.transactions)
//            
//            CategoriesView()
//                .tabItem { Label("categories", systemImage: "bookmark") }
//                .tag(Tab.settings)
//        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: models, inMemory: true)
}
