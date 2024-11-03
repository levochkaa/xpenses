// CategoryIcon.swift

import Foundation

enum CategoryIcon: String, Identifiable, CaseIterable, Codable {
    case airplane, pill, forkKnife, wineglass, dollarsign, gamecontroller, creditcard, basket, gift, banknote, house
    case percent, flame, simcard, carSide, scooter, bus, tshirt
    
    var id: String { rawValue }
    var image: String { rawValue.map { $0.isUppercase ? ".\($0.lowercased())" : "\($0)" }.joined() }
    // TODO: localizations
    var name: String {
        rawValue.map { $0.isUppercase ? " \($0.lowercased())" : "\($0)" }.joined().capitalized
    }
    
    func filtered(query: String) -> Bool {
        name.lowercased().contains(query)
    }
}
