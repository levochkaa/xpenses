// Category.swift

import SwiftUI
import SwiftData

enum CategoryIcon: String, Identifiable, CaseIterable, Codable {
    case airplane, pill, forkKnife, wineglass, dollarsign, gamecontroller, creditcard, basket, gift, banknote, house
    case percent, flame, simcard, carSide, scooter, bus
    
    var id: String { rawValue }
    var image: String { rawValue.map { $0.isUppercase ? ".\($0.lowercased())" : "\($0)" }.joined() }
    var name: String {
        rawValue.map { $0.isUppercase ? " \($0.lowercased())" : "\($0)" }.joined().capitalized
    }
}

@Model final class Category: Identifiable {
    @Attribute(.unique) let id = UUID()
    var name: String
    var icon: CategoryIcon
    
    var colorComponents: ColorComponents
    var color: Color {
        Color(
            red: colorComponents.red,
            green: colorComponents.green,
            blue: colorComponents.blue,
            opacity: colorComponents.opacity
        )
    }
    
    init(name: String, icon: CategoryIcon, color: Color) {
        self.name = name
        self.icon = icon
        self.colorComponents = color.components
    }
}

//enum CategoryType: String, Identifiable, CaseIterable, Codable {
//    case expense, income
//    
//    var id: String { rawValue }
//    var name: String { rawValue }
//}
