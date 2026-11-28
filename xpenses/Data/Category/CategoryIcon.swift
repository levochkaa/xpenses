// CategoryIcon.swift

import Foundation

/// The icon a category record stores. Never add a case: a version without it fails to decode the record that
/// CloudKit brings from a newer device and crashes. Newer icons are `CategorySymbol`s kept in iCloud key-value
/// storage (`CategorySymbols`); the record keeps a close one of these for older versions.
enum CategoryIcon: String, Identifiable, CaseIterable, Codable {
    case airplane, pill, forkKnife, wineglass, dollarsign, gamecontroller, creditcard, basket, gift, banknote, house
    case percent, flame, simcard, carSide, scooter, bus, tshirt

    var id: String { rawValue }

    var symbol: CategorySymbol { CategorySymbol(rawValue: rawValue) ?? .creditcard }
}
