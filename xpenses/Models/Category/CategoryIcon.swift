// CategoryIcon.swift

import Foundation

enum CategoryIcon: String, Identifiable, CaseIterable, Codable {
    case airplane, pill, forkKnife, wineglass, dollarsign, gamecontroller, creditcard, basket, gift, banknote, house
    case percent, flame, simcard, carSide, scooter, bus, tshirt
    
    var id: String { rawValue }
    var image: String { rawValue.map { $0.isUppercase ? ".\($0.lowercased())" : "\($0)" }.joined() }
    var name: String {
        switch self {
        case .airplane: "Airplane"
        case .pill: "Pill"
        case .forkKnife: "Fork knife"
        case .wineglass: "Wine glass"
        case .dollarsign: "Dollar sign"
        case .gamecontroller: "Game controller"
        case .creditcard: "Credit card"
        case .basket: "Basket"
        case .gift: "Gift"
        case .banknote: "Banknote"
        case .house: "House"
        case .percent: "Percent"
        case .flame: "Flame"
        case .simcard: "SIM card"
        case .carSide: "Car"
        case .scooter: "Scooter"
        case .bus: "Bus"
        case .tshirt: "T-Shirt"
        }
    }
    
    func filtered(query: String) -> Bool {
        name.localized.lowercased().contains(query)
    }
}
