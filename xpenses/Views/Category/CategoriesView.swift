// CategoriesView.swift

import SwiftUI
import SwiftData

struct CategoriesView: View {
    @State private var showAddCategory = false
    @State private var showPaywallView = false
    @State private var editCategory: Category?
    @State private var editMode: EditMode = .inactive
    @State private var selectedCategoriesIDs = Set<Category.ID>()
    @State private var query = ""
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    private var categories: [Category] {
        let categories = dataStore.categories.sorted(by: { $0.order < $1.order })
        guard !query.isEmpty else { return categories }
        return categories.filter { $0.filtered(query: query.lowercased()) }
    }
    
    var body: some View {
        NavigationStack {
            If(categories.isEmpty) {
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
            } else: {
                List(selection: $selectedCategoriesIDs) {
                    ForEach(categories) { category in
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
                .contextMenu(forSelectionType: Category.ID.self) { _ in
                    Button("deselect", systemImage: "circle") {
                        withAnimation {
                            editMode = .inactive
                        }
                    }
                    Button("delete", systemImage: "trash", role: .destructive) {
                        Task.background {
                            let categories = await categories
                            await modelActor.delete(
                                models: selectedCategoriesIDs.compactMap { id in
                                    categories.first { $0.id == id }
                                }
                            )
                            await main {
                                withAnimation {
                                    editMode = .inactive
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("categories")
            .searchable(text: $query, prompt: "search categories...")
            .sheet(isPresented: $showPaywallView) {
                PaywallView()
                    .presentationCornerRadius(30)
            }
            .sheet(item: $editCategory) { category in
                CategoryView(category: category)
                    .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showAddCategory) {
                CategoryView(category: nil)
                    .presentationCornerRadius(30)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(systemImage: editMode == .active ? "checkmark" : "pencil") {
                        withAnimation {
                            editMode = editMode == .active ? .inactive : .active
                        }
                    }
                    .bold()
                    .disabled(categories.isEmpty)
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    if editMode == .active {
                        Button(systemImage: "trash", role: .destructive) {
                            Task.background {
                                let categories = await categories
                                await modelActor.delete(
                                    models: selectedCategoriesIDs.compactMap { id in
                                        categories.first { $0.id == id }
                                    }
                                )
                                await main {
                                    withAnimation {
                                        editMode = .inactive
                                    }
                                }
                            }
                        }
                        .bold()
                        .tint(.red)
                        .disabled(selectedCategoriesIDs.isEmpty)
                    } else {
                        Button(systemImage: "plus") {
                            if categories.count < 5 || isSubscribed {
                                showAddCategory = true
                            } else {
                                showPaywallView = true
                            }
                        }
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
        .swipeActions(edge: .leading) {
            Button(systemImage: "pencil") {
                editCategory = category
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing) {
            Button(systemImage: "trash", role: .destructive) {
                Task.background {
                    await modelActor.delete(model: category)
                }
            }
        }
        .contextMenu {
            if selectedCategoriesIDs.contains(category.id) {
                Button("deselect", systemImage: "circle") {
                    withAnimation {
                        _ = selectedCategoriesIDs.remove(category.id)
                    }
                }
            } else {
                Button("select", systemImage: "checkmark.circle") {
                    withAnimation {
                        editMode = .active
                        selectedCategoriesIDs.insert(category.id)
                    }
                }
            }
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
    CategoriesView()
        .modelContainer(for: models, inMemory: true)
}
