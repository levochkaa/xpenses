// CategoryView.swift

import SwiftUI
import SwiftData

struct CategoryView: View {
    private let category: Category?
    
    @State private var name: String = ""
    @State private var icon: CategoryIcon = .creditcard
    @State private var color: Color = .accentColor
    @State private var type: TransactionType = .expense
    
    @State private var showSelectIcon = false
    
    @FocusState private var focused
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    
    init(category: Category?) {
        self.category = category
        if let category {
            self._name = State(initialValue: category.name)
            self._icon = State(initialValue: category.icon)
            self._color = State(initialValue: category.color)
            self._type = State(initialValue: category.type)
        }
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Picker(selection: $type) {
                    ForEach(TransactionType.allCases) { type in
                        Text(type.name)
                            .tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .listRowSeparator(.hidden)
                
                row(name: "name") {
                    TextField("name", text: $name)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .focused($focused)
                        .onAppear {
                            if category == nil { focused = true }
                        }
                }
                
                Button {
                    showSelectIcon = true
                } label: {
                    HStack {
                        Text("icon")
                        Spacer()
                        CategoryIconView(icon: icon)
                    }
                }
                .foregroundStyle(.primary)
                
                ColorPicker("color", selection: $color, supportsOpacity: true)
            }
            .padding(.top, topPaddingListConstant)
            .bold()
            .multilineTextAlignment(.trailing)
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showSelectIcon) {
                SelectCategoryIconView(icon: $icon)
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
                    Text("\(category == nil ? "add" : "edit") category")
                        .bold()
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button("save", action: save)
                        .bold()
                        .disabled(name.isEmpty)
                }
            }
        }
    }
    
    func row(name: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack {
            Text(name)
            content()
        }
    }
    
    func save() {
        if let category {
            context.edit(model: category) {
                $0.name = name
                $0.icon = icon
                $0.colorComponents = color.components
                $0.type = type
            }
        } else {
            context.add(
                model: Category(
                    name: name,
                    icon: icon,
                    color: color,
                    type: type
                )
            )
        }
        dismiss()
    }
}

#Preview {
    CategoryView(category: nil)
        .modelContainer(for: models, inMemory: true)
}
