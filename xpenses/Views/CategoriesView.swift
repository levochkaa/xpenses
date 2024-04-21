// CategoriesView.swift

import SwiftUI
import SwiftData

struct CategoriesView: View {
    @State private var editCategory: Category?
    @State private var editMode: EditMode = .inactive
    @State private var query = ""
    
    @Query(sort: \Category.order) private var categories: [Category]
    
    @Environment(\.modelContext) private var context
    
    var filteredCategories: [Category] {
        guard !query.isEmpty else { return categories }
        return categories.filter { $0.filtered(query: query.lowercased()) }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                if categories.isEmpty {
                    ScrollView {
                        ContentUnavailableView(
                            "no categories available",
                            systemImage: "bookmark.slash",
                            description: Text("create one with a plus button")
                        )
                        .frame(height: screenSize.height / 1.5)
                    }
                } else {
                    List {
                        ForEach(filteredCategories) { category in
                            item(category)
                        }
                        .onMove { from, to in
                            var tempCategories = categories
                            tempCategories.move(fromOffsets: from, toOffset: to)
                            tempCategories
                                .enumerated()
                                .forEach { index, temp in
                                    categories.first(where: { $0.id == temp.id })?.order = index
                                }
                        }
                    }
                    .environment(\.editMode, $editMode)
                }
            }
            .navigationTitle("categories")
            .searchable(text: $query, prompt: Text("search categories..."))
            .sheet(item: $editCategory) { category in
                CategoryView(category: category)
                    .presentationCornerRadius(30)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(editMode == .active ? "done" : "edit") {
                        withAnimation {
                            editMode = editMode == .active ? .inactive : .active
                        }
                    }
                    .bold()
                    .disabled(categories.isEmpty)
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(systemImage: "plus") {
                        Navigation.shared.showAddCategory = true
                    }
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
    }
}

#Preview {
    CategoriesView()
        .modelContainer(for: models, inMemory: true)
}
