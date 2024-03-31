// SettingsView.swift

import SwiftUI

enum SettingsRoute: String, Identifiable {
    case wallets, categories
    var id: String { rawValue }
}

struct SettingsView: View {
    @State private var route: SettingsRoute?
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                Button {
                    route = .wallets
                } label: {
                    Label("wallets", systemImage: "creditcard")
                }
                .foregroundStyle(.primary)
                
                Button {
                    route = .categories
                } label: {
                    Label("categories", systemImage: "bookmark")
                }
                .foregroundStyle(.primary)
            }
            .navigationTitle("settings")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("cancel") {
                        dismiss()
                    }
                }
            }
            .sheet(item: $route) { route in
                switch route {
                    case .wallets:
                        WalletsView()
                    case .categories:
                        CategoriesView()
                }
            }
            .overlay(alignment: .bottom) {
                Button {
                    dismiss()
                } label: {
                    Circle()
                        .frame(width: 58, height: 58)
                        .overlay {
                            Image(systemName: "xmark")
                                .bold()
                                .font(.title)
                                .foregroundStyle(.white)
                        }
                }
                .padding()
            }
        }
    }
}
