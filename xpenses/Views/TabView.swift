// TabView.swift

import SwiftUI

struct TabView: View {
    @Binding var selectedTab: Tab?
    
    var body: some View {
        VStack {
            Divider()
            HStack(spacing: 0) {
                Spacer()
                tab(.wallets, title: "wallets", systemImage: "creditcard.fill")
                Spacer()
                tab(.transactions, title: "transactions", systemImage: "arrow.left.arrow.right")
                Spacer()
                tab(.categories, title: "categories", systemImage: "bookmark.fill")
                Spacer()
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
            VStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.title2)
                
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
