// SelectCategoryView.swift

import SwiftUI
import SwiftData

struct SelectCategoryView: View {
    @Binding var category: Category?
    let type: TransactionType
    
    @State private var showAddCategory = false
    @State private var editCategory: Category?
    @State private var query = ""
    
    @Query private var categories: [Category]
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ZStack {
                if categories.isEmpty {
                    ContentUnavailableView(
                        "no categories available",
                        systemImage: "bookmark.slash",
                        description: Text("create one with a plus button")
                    )
                } else {
                    List(
                        categories
                            .filter { $0.type == type }
                            .filter {
                                guard !query.isEmpty else { return true }
                                return $0.name.lowercased().contains(query.lowercased())
                            }
                    ) { category in
                        item(category)
                    }
                }
            }
            .padding(.top, topPaddingListConstant)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("search categories..."))
            .sheet(isPresented: $showAddCategory) {
                CategoryView(category: nil)
                    .presentationCornerRadius(30)
            }
            .sheet(item: $editCategory) { category in
                CategoryView(category: category)
                    .presentationCornerRadius(30)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("cancel") {
                        dismiss()
                    }
                    .bold()
                }
                
                ToolbarItem(placement: .principal) {
                    Text("select category")
                        .bold()
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(systemImage: "plus") {
                        showAddCategory = true
                    }
                    .bold()
                }
            }
        }
    }
    
    func item(_ category: Category) -> some View {
        Button {
            withAnimation { self.category = category }
            dismiss()
        } label: {
            HStack {
                CategoryIconView(icon: category.icon, color: category.color)
                Text(category.name)
                Spacer()
                if self.category == category {
                    Image(systemName: "checkmark")
                }
            }
        }
        .foregroundStyle(.primary)
        .contextMenu {
            Button("edit", systemImage: "pencil") {
                editCategory = category
            }
            
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(model: category)
            }
            .tint(.red)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(model: category)
            }
            .tint(.red)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button("edit", systemImage: "pencil") {
                editCategory = category
            }
            .tint(.orange)
        }
    }
}

#Preview {
    SelectCategoryView(category: .constant(nil), type: .expense)
        .modelContainer(for: models, inMemory: true)
}

