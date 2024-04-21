// Category.swift

import SwiftUI
import SwiftData

typealias Category = Category1

extension Category {
    var color: Color {
        Color(
            red: colorComponents.red,
            green: colorComponents.green,
            blue: colorComponents.blue,
            opacity: colorComponents.opacity
        )
    }
    
    func filtered(query: String) -> Bool {
        name.lowercased().contains(query)
        || icon.name.lowercased().contains(query)
        || icon.image.lowercased().contains(query)
        || type.name.lowercased().contains(query)
    }
}

@Model final class Category1: Identifiable {
    let id = UUID()
    var name: String = ""
    var icon: CategoryIcon = CategoryIcon.creditcard
    var colorComponents: ColorComponents = ColorComponents(red: 0, green: 0, blue: 0, opacity: 0)
    var type: TransactionType = TransactionType.expense
    var order: Int = 0
    
    init(name: String, icon: CategoryIcon, color: Color, type: TransactionType, order: Int = 0) {
        self.name = name
        self.icon = icon
        self.colorComponents = color.components
        self.type = type
        self.order = 0
    }
}
