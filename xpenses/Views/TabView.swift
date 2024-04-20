// TabView.swift

import SwiftUI

struct TabView: View {
    @Binding var selectedTab: Tab?
    
    let columns = Array(repeating: GridItem(.fixed(screenSize.width / 3), spacing: 0, alignment: .bottom), count: 3)
    
    var body: some View {
        VStack(spacing: 3) {
            Divider()
            LazyVGrid(columns: columns, spacing: 0) {
                tab(.wallets, title: "wallets", systemImage: "creditcard.fill")
                tab(.transactions, title: "transactions", systemImage: "arrow.left.arrow.right")
                tab(.categories, title: "categories", systemImage: "bookmark.fill")
            }
        }
        .background(.ultraThinMaterial)
    }
    
    func tab(_ tab: Tab, title: String, systemImage: String) -> some View {
        Button {
            withAnimation {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: systemImage)
                    .font(.title2)
                    .frame(height: 27)
                
                Text(title)
                    .font(.caption2)
            }
            .foregroundStyle(selectedTab == tab ? Color.accentColor : .gray)
        }
    }
}

#Preview {
    TabView(selectedTab: .constant(.transactions))
}
