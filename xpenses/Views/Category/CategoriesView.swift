// CategoriesView.swift

import SwiftData
import SwiftUI

// MARK: - CategoriesView

struct CategoriesView: View {
    @Environment(\.library) private var library
    @State private var type = CategoryType.expense
    @State private var edit: Category?
    @State private var add = false

    private var categories: [Category] { library.topCategories.filter { $0.type == type } }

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
                            VStack(alignment: .leading, spacing: 1) {
                                // Color, not the hierarchical style: in a button that resolves to the tint.
                                Text(category.name.localized).foregroundStyle(Color.primary)
                                let subcategories = library.subcategories(of: category.id)
                                if !subcategories.isEmpty {
                                    Text(subcategories.map(\.name.localized).formatted(.list(
                                        type: .and,
                                        width: .narrow,
                                    )))
                                    .font(.subheadline)
                                    .foregroundStyle(Color.secondary)
                                    .lineLimit(1)
                                }
                            }
                            Spacer()
                        }
                    }
                    .swipeActions {
                        Button("Delete", systemImage: "trash", role: .destructive) {
                            let subcategories = library.subcategories(of: category.id)
                            for subcategory in subcategories {
                                Subcategories.shared.set(subcategory.id, parent: nil)
                                Persistence.context.delete(subcategory)
                            }
                            CategorySymbols.shared.update([:], removing: ([category] + subcategories).map(\.id))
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
    /// A subcategory being edited: an existing one has its record.
    struct SubcategoryDraft: Identifiable, Equatable {
        let id = UUID()
        var category: Category?
        var name: String
    }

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
    @FocusState private var focusedSubcategory: SubcategoryDraft.ID?
    @State private var name: String
    @State private var icon: CategorySymbol
    @State private var color: Color
    @State private var type: CategoryType
    @State private var subcategories: [SubcategoryDraft]?

    let category: Category?

    private var drafts: Binding<[SubcategoryDraft]> {
        Binding(
            get: {
                subcategories ?? library.subcategories(of: category?.id).map {
                    SubcategoryDraft(category: $0, name: $0.name.localized)
                }
            },
            set: { subcategories = $0 },
        )
    }

    init(category: Category?, type: CategoryType) {
        self.category = category
        _name = State(initialValue: category?.name.localized ?? "")
        _icon = State(initialValue: category.map {
            CategorySymbol.of($0.icon, saved: CategorySymbols.shared.symbols[$0.id])
        } ?? .basket)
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
                if library.parent(of: category?.id) == nil {
                    Section {
                        ForEach(drafts) { $draft in
                            HStack(spacing: 12) {
                                SymbolTile(symbol: icon.filledImage, color: color, size: 28)
                                TextField("Subcategory", text: $draft.name)
                                    .focused($focusedSubcategory, equals: draft.id)
                                    .submitLabel(.done)
                            }
                        }
                        .onDelete { drafts.wrappedValue.remove(atOffsets: $0) }
                        .onMove { drafts.wrappedValue.move(fromOffsets: $0, toOffset: $1) }
                        Button("Add subcategory", systemImage: "plus") {
                            let draft = SubcategoryDraft(name: "")
                            drafts.wrappedValue.append(draft)
                            focusedSubcategory = draft.id
                        }
                    } header: {
                        Text("Subcategories")
                    } footer: {
                        Text(
                            "Pick one under its category when you add a transaction. Transactions with a note that starts with its name move into it.",
                        )
                    }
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
                        ForEach(CategorySymbol.allCases) { item in
                            SymbolTile(
                                symbol: item.filledImage,
                                color: item == icon ? color : Color(.tertiaryLabel),
                                size: 42,
                            )
                            .onTapGesture { icon = item }
                            .accessibilityElement()
                            .accessibilityLabel(Text(item.name))
                            .accessibilityAddTraits(item == icon ? [.isButton, .isSelected] : .isButton)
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
        let context = Persistence.context
        let saved: Category
        if let category {
            if category.name.localized != name { category.name = name }
            CategorySymbols.shared.set(icon, for: category)
            category.colorComponents = color.components
            category.type = type
            saved = category
        } else {
            saved = Category(
                name: name,
                icon: icon.stored,
                color: color,
                type: type,
                order: (library.topCategories.map(\.order).max() ?? -1) + 1,
            )
            context.insert(saved)
            CategorySymbols.shared.set(icon, for: saved)
        }
        if library.parent(of: saved.id) == nil { save(drafts.wrappedValue, of: saved, context: context) }
        Ledger.commit()
        dismiss()
    }

    /// Subcategories look like their parent. A removed one gives its transactions back to the parent; a new one
    /// takes the parent's transactions whose note starts with its name.
    private func save(_ drafts: [SubcategoryDraft], of parent: Category, context: ModelContext) {
        let kept = Set(drafts.compactMap(\.category?.id))
        for old in library.subcategories(of: parent.id) where !kept.contains(old.id) {
            let oldID: UUID? = old.id
            let transactions = (try? context.fetch(FetchDescriptor<WalletTransaction>(
                predicate: #Predicate { $0.categoryID == oldID },
            ))) ?? []
            for transaction in transactions {
                transaction.categoryID = parent.id
            }
            Subcategories.shared.set(old.id, parent: nil)
            context.delete(old)
        }
        var order = 0
        for draft in drafts {
            let name = draft.name.trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty else { continue }
            let subcategory: Category
            if let existing = draft.category {
                if existing.name.localized != name { existing.name = name }
                subcategory = existing
            } else {
                subcategory = Category(name: name, icon: parent.icon, color: parent.color, type: parent.type)
                context.insert(subcategory)
                Subcategories.shared.set(subcategory.id, parent: parent.id)
                Subcategories.adopt(subcategory, parent: parent.id, context: context)
            }
            CategorySymbols.shared.set(icon, for: subcategory)
            subcategory.colorComponents = parent.colorComponents
            subcategory.type = parent.type
            subcategory.order = order
            order += 1
        }
    }
}
