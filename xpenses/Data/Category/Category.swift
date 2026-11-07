// Category.swift

import SwiftData
import SwiftUI

typealias Category = Category1

extension Category {
    var color: Color {
        Color(
            red: colorComponents.red,
            green: colorComponents.green,
            blue: colorComponents.blue,
            opacity: colorComponents.opacity,
        )
    }
    
    func filtered(query: String) -> Bool {
        name.localized.lowercased().contains(query)
            || icon.filtered(query: query)
            || type.name.localized.lowercased().contains(query)
    }
}

// MARK: - Category1

@Model final class Category1: Identifiable, DataModel {
    var id = UUID()
    var name = ""
    var icon = CategoryIcon.creditcard
    var colorComponents = ColorComponents(red: 0, green: 0, blue: 0, opacity: 0)
    var type = CategoryType.expense
    var order = 0
    
    init(
        id: String = UUID().uuidString,
        name: String,
        icon: CategoryIcon,
        color: Color,
        type: CategoryType,
        order: Int = 0,
    ) {
        self.id = UUID(uuidString: id) ?? UUID()
        self.name = name
        self.icon = icon
        self.colorComponents = color.components
        self.type = type
        self.order = order
    }
}

extension [Category] {
    static var `default`: [Category] {
        [
            .init(
                id: "00000000-0000-0000-0000-000000000000",
                name: "Salary",
                icon: .dollarsign,
                color: Color(hex: 0x14C27A),
                type: .income,
                order: 0,
            ),
            .init(
                id: "00000000-0000-0000-0000-000000000001",
                name: "Transport",
                icon: .carSide,
                color: Color(hex: 0x3B82F6),
                type: .expense,
                order: 1,
            ),
            .init(
                id: "00000000-0000-0000-0000-000000000002",
                name: "Home",
                icon: .house,
                color: Color(hex: 0x06B6D4),
                type: .expense,
                order: 2,
            ),
            .init(
                id: "00000000-0000-0000-0000-000000000003",
                name: "Groceries",
                icon: .basket,
                color: Color(hex: 0xFF9F2E),
                type: .expense,
                order: 3,
            ),
            .init(
                id: "00000000-0000-0000-0000-000000000004",
                name: "Eating out",
                icon: .forkKnife,
                color: Color(hex: 0xFF4F9A),
                type: .expense,
                order: 4,
            ),
            .init(
                id: "00000000-0000-0000-0000-000000000005",
                name: "Clothes",
                icon: .tshirt,
                color: Color(hex: 0x8B5CF6),
                type: .expense,
                order: 5,
            ),
            .init(
                id: "00000000-0000-0000-0000-000000000006",
                name: "Entertainment",
                icon: .gamecontroller,
                color: Color(hex: 0xFF5B6B),
                type: .expense,
                order: 6,
            ),
            .init(
                id: "00000000-0000-0000-0000-000000000007",
                name: "Subscriptions",
                icon: .creditcard,
                color: Color(hex: 0x14B8A6),
                type: .expense,
                order: 7,
            ),
        ]
    }
}
