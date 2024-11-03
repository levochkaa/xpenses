// CategoryType.swift

import SwiftUI

enum CategoryType: String, Identifiable, CaseIterable, Codable {
    case expense, income
    
    var id: String { rawValue }
    var name: String { rawValue.capitalized.localized }
}
