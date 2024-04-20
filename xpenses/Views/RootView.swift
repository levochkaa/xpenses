// RootView.swift

import SwiftUI
import SwiftData

var screenSize: CGSize { UIScreen.main.bounds.size }

struct RootView: View {
    @State private var tab: Tab? = .transactions
    
    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                WalletsView()
                    .frame(size: screenSize)
                    .id(Tab.wallets)
                
                TransactionsView()
                    .frame(size: screenSize)
                    .id(Tab.transactions)
                
                CategoriesView()
                    .frame(size: screenSize)
                    .id(Tab.categories)
            }
            .scrollTargetLayout()
        }
        .ignoresSafeArea()
        .scrollPosition(id: $tab)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .overlay(alignment: .bottom) {
            TabView(selectedTab: $tab)
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: models, inMemory: true)
}
