// CategoriesView.swift

import SwiftData
import SwiftUI

// MARK: - CategoriesView

struct CategoriesView: View {
    @Environment(\.library) private var library
    @State private var type = CategoryType.expense
    @State private var edit: Category?
    @State private var add = false

    private var categories: [Category] { library.categories.filter { $0.type == type } }

    var body: some View {
        List {
            Section {
                Picker("Type", selection: $type) {
                    Text("Expenses").tag(CategoryType.expense)
                    Text("Income").tag(CategoryType.income)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section {
                ForEach(categories) { category in
                    Button { edit = category } label: {
                        HStack(spacing: 12) {
                            CategoryTile(category: category, size: 36)
                            Text(category.name.localized).foregroundStyle(.primary)
                            Spacer()
                        }
                    }
                    .swipeActions {
                        Button("Delete", systemImage: "trash", role: .destructive) {
                            Persistence.context.delete(category)
                            Ledger.commit()
                        }
                    }
                }
                .onMove { from, to in
                    var list = categories
                    list.move(fromOffsets: from, toOffset: to)
                    for (index, category) in list.enumerated() {
                        category.order = index
                    }
                    Ledger.commit()
                }
            }
        }
        .navigationTitle("Categories")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { EditButton() }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Add category", systemImage: "plus") { add = true }
            }
        }
        .sheet(item: $edit) { CategoryEditor(category: $0, type: $0.type) }
        .sheet(isPresented: $add) { CategoryEditor(category: nil, type: type) }
    }
}

// MARK: - CategoryEditor

struct CategoryEditor: View {
    static let palette: [Color] = [
        Color(hex: 0x5B4BFF), Color(hex: 0x8B5CF6), Color(hex: 0xD946EF), Color(hex: 0xFF4F9A), Color(hex: 0xFF5B6B),
        Color(hex: 0xFF7A1A),
        Color(hex: 0xFF9F2E), Color(hex: 0xF5C518), Color(hex: 0x84CC16), Color(hex: 0x14C27A), Color(hex: 0x14B8A6),
        Color(hex: 0x06B6D4),
        Color(hex: 0x3B82F6), Color(hex: 0x64748B),
    ]

    @Environment(\.library) private var library
    @Environment(\.dismiss) private var dismiss
    @FocusState private var nameFocused
    @State private var name: String
    @State private var icon: CategoryIcon
    @State private var color: Color
    @State private var type: CategoryType

    let category: Category?

    init(category: Category?, type: CategoryType) {
        self.category = category
        _name = State(initialValue: category?.name.localized ?? "")
        _icon = State(initialValue: category?.icon ?? .basket)
        _color = State(initialValue: category?.color ?? Self.palette[0])
        _type = State(initialValue: category?.type ?? type)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 14) {
                        SymbolTile(symbol: icon.filledImage, color: color, size: 76)
                        TextField("Name", text: $name)
                            .font(.title3.weight(.bold))
                            .multilineTextAlignment(.center)
                            .focused($nameFocused)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }
                Section {
                    Picker("Type", selection: $type) {
                        Text("Expense").tag(CategoryType.expense)
                        Text("Income").tag(CategoryType.income)
                    }
                    .pickerStyle(.segmented)
                }
                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 12) {
                        ForEach(Self.palette.indices, id: \.self) { index in
                            let swatch = Self.palette[index]
                            Circle()
                                .fill(swatch.gradient)
                                .frame(width: 34, height: 34)
                                .overlay {
                                    if swatch.components.hex == color.components.hex {
                                        Image(systemName: "checkmark")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .onTapGesture { color = swatch }
                        }
                    }
                    .padding(.vertical, 4)
                    ColorPicker("Custom color", selection: $color, supportsOpacity: false)
                }
                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(CategoryIcon.allCases) { item in
                            SymbolTile(
                                symbol: item.filledImage,
                                color: item == icon ? color : Color(.tertiaryLabel),
                                size: 42,
                            )
                            .onTapGesture { icon = item }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle(category == nil ? "New category" : "Edit category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", action: save)
                        .buttonStyle(.glassProminent)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { if category == nil { nameFocused = true } }
        }
    }

    private func save() {
        if let category {
            if category.name.localized != name { category.name = name }
            category.icon = icon
            category.colorComponents = color.components
            category.type = type
        } else {
            Persistence.context.insert(Category(
                name: name,
                icon: icon,
                color: color,
                type: type,
                order: (library.categories.map(\.order).max() ?? -1) + 1,
            ))
        }
        Ledger.commit()
        dismiss()
    }
}
