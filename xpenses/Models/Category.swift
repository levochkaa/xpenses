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
}

@Model final class Category1: Identifiable {
    @Attribute(.unique) let id = UUID()
    var name: String
    var icon: CategoryIcon
    var colorComponents: ColorComponents
    var type = TransactionType.expense
    
    init(name: String, icon: CategoryIcon, color: Color, type: TransactionType) {
        self.name = name
        self.icon = icon
        self.colorComponents = color.components
        self.type = type
    }
}
