// SelectCategoryView.swift

import SwiftUI
import SwiftData

struct SelectCategoryView: View {
    @Binding var category: Category?
    let type: TransactionType
    
    @State private var showAddCategory = false
    @State private var editCategory: Category?
    @State private var query = ""
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    @Environment(\.dataStore) private var dataStore
    private var categories: [Category] {
        let categories = dataStore.categories
            .sorted(by: { $0.order < $1.order })
            .filter { $0.type.rawValue == type.rawValue }
        guard !query.isEmpty else { return categories }
        return categories.filter { $0.filtered(query: query.lowercased()) }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                if categories.isEmpty {
                    ScrollView {
                        ContentUnavailableView {
                            Label("no categories available", systemImage: "bookmark.slash")
                        } description: {
                            Text("create one with a plus button")
                        } actions: {
                            Button {
                                showAddCategory = true
                            } label: {
                                Label("add category", systemImage: "plus")
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .frame(height: screenSize.height / 1.5)
                    }
                } else {
                    List(categories) { category in
                        item(category)
                    }
                    .listTopPadding()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("select category")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "search categories...")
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
        .swipeActions(edge: .leading) {
            Button("edit", systemImage: "pencil") {
                editCategory = category
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing) {
            Button("delete", systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: category)
                }
            }
        }
        .contextMenu {
            Button("edit", systemImage: "pencil") {
                editCategory = category
            }
            Button("delete", systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: category)
                }
            }
        }
    }
}

#Preview {
    SelectCategoryView(category: .constant(nil), type: .expense)
        .modelContainer(for: models, inMemory: true)
}

