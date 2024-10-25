// SelectWalletIconView.swift

import SwiftUI
import SwiftData

struct SelectWalletIconView: View {
    @Binding var icon: DynamicWalletIcon?
    
    @State private var showAddWalletIcon = false
    @State private var showPaywallView = false
    @State private var query = ""
    @State private var editWalletIcon: DynamicWalletIcon?
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    private var icons: [DynamicWalletIcon] {
        let icons = dataStore.icons
        guard !query.isEmpty else { return icons }
        return icons.filter { $0.filtered(query: query.lowercased()) }
    }
    
    var body: some View {
        NavigationStack {
            List(icons) { icon in
                item(icon)
            }
            .listTopPadding()
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("select icon")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "search icons...")
            .sheet(isPresented: $showPaywallView) {
                PaywallView()
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showAddWalletIcon) {
                AddWalletIconView(icon: nil)
                    .presentationCornerRadius(30)
            }
            .sheet(item: $editWalletIcon) { icon in
                AddWalletIconView(icon: icon)
                    .presentationCornerRadius(30)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(systemImage: "xmark") {
                        dismiss()
                    }
                    .bold()
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(systemImage: "plus") {
                        if isSubscribed {
                            showAddWalletIcon = true
                        } else {
                            showPaywallView = true
                        }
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
            Button(systemImage: "pencil") {
                editWalletIcon = icon
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing) {
            Button(systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: icon)
                }
            }
        }
        .contextMenu {
            Button("edit", systemImage: "pencil") {
                editWalletIcon = icon
            }
            Button("delete", systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: icon)
                }
            }
        }
    }
}
