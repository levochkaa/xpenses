// SelectWalletIconView.swift

import SwiftUI
import SwiftData

struct SelectWalletIconView: View {
    @Binding var icon: WalletIcon?
    
    @State private var query = ""
    
    @Environment(\.dismiss) private var dismiss
    
    private let icons: [WalletIcon] = .allCases
    private var filteredIcons: [WalletIcon] {
        guard !query.isEmpty else { return icons }
        return icons.filter { $0.filtered(query: query.lowercased()) }
    }
    
    var body: some View {
        NavigationStack {
            List(filteredIcons) { icon in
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
            }
            .listTopPadding()
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("select icon")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "search icons...")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("cancel") {
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}
