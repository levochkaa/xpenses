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
                        Text(icon.name)
                        Spacer()
                        if icon == self.icon {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                .foregroundStyle(.primary)
            }
            .padding(.top, topPaddingListConstant)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("search icons..."))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("cancel") {
                        dismiss()
                    }
                    .bold()
                }
                
                ToolbarItem(placement: .principal) {
                    Text("select icon")
                        .bold()
                }
            }
        }
    }
}
