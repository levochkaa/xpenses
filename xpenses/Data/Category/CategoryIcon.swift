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
    
    /// Filled SF Symbol for colored tiles, widgets and the Live Activity.
    var filledImage: String {
        switch self {
        case .airplane: "airplane"
        case .pill: "pill.fill"
        case .forkKnife: "fork.knife"
        case .wineglass: "wineglass.fill"
        case .dollarsign: "dollarsign"
        case .gamecontroller: "gamecontroller.fill"
        case .creditcard: "creditcard.fill"
        case .basket: "basket.fill"
        case .gift: "gift.fill"
        case .banknote: "banknote.fill"
        case .house: "house.fill"
        case .percent: "percent"
        case .flame: "flame.fill"
        case .simcard: "simcard.fill"
        case .carSide: "car.side.fill"
        case .scooter: "scooter"
        case .bus: "bus.fill"
        case .tshirt: "tshirt.fill"
        }
    }

    func filtered(query: String) -> Bool {
        name.localized.lowercased().contains(query)
    }
}
