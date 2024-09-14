// SelectWalletIconView.swift

import SwiftUI
import SwiftData

struct SelectWalletIconView: View {
    @Binding var icon: DynamicWalletIcon?
    
    @State private var showAddWalletIcon = false
    @State private var query = ""
    @State private var editWalletIcon: DynamicWalletIcon?
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    
    @Query private var walletIcons: [DynamicWalletIcon]
    private var filteredWalletIcons: [DynamicWalletIcon] {
        guard !query.isEmpty else { return walletIcons }
        return walletIcons.filter { $0.filtered(query: query.lowercased()) }
    }
    
    var body: some View {
        NavigationStack {
            List(filteredWalletIcons) { icon in
                item(icon)
            }
            .listTopPadding()
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("select icon")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "search icons...")
            .sheet(isPresented: $showAddWalletIcon) {
                AddWalletIconView(icon: nil)
                    .presentationCornerRadius(30)
            }
            .sheet(item: $editWalletIcon) { walletIcon in
                AddWalletIconView(icon: walletIcon)
                    .presentationCornerRadius(30)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("cancel") {
                        dismiss()
                    }
                    .bold()
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(systemImage: "plus") {
                        showAddWalletIcon = true
                    }
                    .bold()
                }
            }
        }
    }
    
    func item(_ icon: DynamicWalletIcon) -> some View {
        Button {
            withAnimation { self.icon = icon }
            dismiss()
        } label: {
            HStack {
                WalletIconView(icon: icon)
                Text(icon.name)
                Spacer()
                if icon == self.icon {
                    Image(systemName: "checkmark")
                }
            }
        }
        .foregroundStyle(.primary)
        .swipeActions(edge: .leading) {
            Button("edit", systemImage: "pencil") {
                editWalletIcon = icon
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing) {
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(model: icon)
            }
        }
        .contextMenu {
            Button("edit", systemImage: "pencil") {
                editWalletIcon = icon
            }
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(model: icon)
            }
        }
    }
}
