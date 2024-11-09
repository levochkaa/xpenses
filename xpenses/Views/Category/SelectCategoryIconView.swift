// SelectCategoryIconView.swift

import SwiftUI

struct SelectCategoryIconView: View {
    @Binding var icon: CategoryIcon
    
    @State private var query = ""
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List(
                CategoryIcon.allCases
                    .filter {
                        guard !query.isEmpty else { return true }
                        return $0.name.lowercased().contains(query.lowercased())
                    }
            ) { icon in
                Button {
                    withAnimation { self.icon = icon }
                    dismiss()
                } label: {
                    HStack {
                        CategoryIconView(icon: icon)
                        Text(icon.name.localized)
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
            .navigationTitle("Select icon")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search icons...")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(systemImage: "xmark") {
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}
