// CategoryView.swift

import SwiftUI
import SwiftData

struct CategoryView: View {
    private let category: Category?
    
    @State private var name: String = ""
    @State private var icon: CategoryIcon = .creditcard
    @State private var color: Color = .accentColor
    @State private var type: CategoryType = .expense
    
    @State private var showSelectIcon = false
    
    @FocusState private var focused
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    
    init(category: Category?) {
        self.category = category
        if let category {
            self._name = State(initialValue: category.name.localized)
            self._icon = State(initialValue: category.icon)
            self._color = State(initialValue: category.color)
            self._type = State(initialValue: category.type)
        }
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Picker(selection: $type) {
                    ForEach(CategoryType.allCases) { type in
                        Text(type.name)
                            .tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .listRowSeparator(.hidden)
                
                row(name: "Name") {
                    TextField("Name", text: $name)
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
                        Text("Icon")
                        Spacer()
                        CategoryIconView(icon: icon)
                    }
                }
                .foregroundStyle(.primary)
                
                ColorPicker("Color", selection: $color, supportsOpacity: true)
            }
            .listTopPadding()
            .bold()
            .multilineTextAlignment(.trailing)
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("\(category == nil ? "Add" : "Edit") category".localized)
            .sheet(isPresented: $showSelectIcon) {
                SelectCategoryIconView(icon: $icon)
                    .presentationCornerRadius(30)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(systemImage: "xmark") {
                        dismiss()
                    }
                    .bold()
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(systemImage: "checkmark", action: save)
                        .bold()
                        .disabled(name.isEmpty)
                }
            }
        }
    }
    
    func row(name: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack {
            Text(name.localized)
            content()
        }
    }
    
    func save() {
        if let category {
            Task.background {
                await modelActor.edit(model: category) {
                    $0.name = await name
                    $0.icon = await icon
                    $0.colorComponents = await color.components
                    $0.type = await type
                }
            }
        } else {
            Task.background {
                await modelActor.add(
                    model: Category(
                        name: name,
                        icon: icon,
                        color: color,
                        type: type
                    )
                )
            }
        }
        dismiss()
    }
}

#Preview {
    CategoryView(category: nil)
        .modelContainer(for: models, inMemory: true)
}
