// RootView.swift

import SwiftUI
import SwiftData

var screenSize: CGSize { UIScreen.main.bounds.size }

struct RootView: View {
    @State private var tab: Tab? = .transactions
    @State private var showAddCategory = false
    @State private var showAddTransaction = false
    @State private var showAddWallet = false
    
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
        .sheet(isPresented: $showAddCategory) {
            CategoryView(category: nil)
                .presentationCornerRadius(30)
        }
        .sheet(isPresented: $showAddTransaction) {
            TransactionView(transaction: nil)
                .presentationCornerRadius(30)
        }
        .sheet(isPresented: $showAddWallet) {
            WalletView(wallet: nil)
                .presentationCornerRadius(30)
        }
        .overlay(alignment: .bottom) {
            VStack(alignment: .trailing) {
                Button {
                    guard let tab else { return }
                    switch tab {
                        case .wallets: showAddWallet = true
                        case .transactions: showAddTransaction = true
                        case .categories: showAddCategory = true
                    }
                } label: {
                    Circle()
                        .frame(width: 58, height: 58)
                        .overlay {
                            Image(systemName: "plus")
                                .bold()
                                .font(.title)
                                .foregroundStyle(.white)
                        }
                }
                .padding(.trailing)
                
                TabView(selectedTab: $tab)
            }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: models, inMemory: true)
}
