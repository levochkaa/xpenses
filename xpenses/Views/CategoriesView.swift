// CategoriesView.swift

import SwiftUI
import SwiftData

struct CategoriesView: View {
    @State private var showAddCategory = false
    @State private var editCategory: Category?
    
    @Query private var categories: [Category]
    
    @Environment(\.modelContext) private var context
    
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
                    List(categories) { category in
                        item(category)
                    }
                }
            }
            .padding(.top, topPaddingListConstant)
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showAddCategory) {
                CategoryView(category: nil)
                    .presentationCornerRadius(30)
            }
            .sheet(item: $editCategory) { category in
                CategoryView(category: category)
                    .presentationCornerRadius(30)
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("categories")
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
            editCategory = category
        } label: {
            HStack {
                CategoryIconView(icon: category.icon, color: category.color)
                Text(category.name)
                Spacer()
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
    CategoriesView()
        .modelContainer(for: models, inMemory: true)
}
