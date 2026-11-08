// String.swift

import Foundation

extension String {
    static let plus = "+" // "\u{002B}"
    static let minus = "-" // "\u{002D}"
//    static let divide = "÷" // "\u{00F7}"
//    static let multiply = "×" // "\u{00D7}"

    var isOperation: Bool { self == .plus || self == .minus }

    var localized: String { NSLocalizedString(self, comment: "") }
}

extension Unicode.Scalar {
    static let plus = Unicode.Scalar(0x002B)!
    static let minus = Unicode.Scalar(0x002D)!
}

extension Character {
    static let plus = Character("+")
    static let minus = Character("-")
}

extension String {
    /// The first letter in upper case, as a title starts: Russian dates come out as «ноябрь» and «пятница, 6 ноября».
    var sentenceCased: String { prefix(1).uppercased() + dropFirst() }
}
