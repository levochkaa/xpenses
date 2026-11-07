// TransactionType.swift

import SwiftUI

enum TransactionType: String, Identifiable, CaseIterable, Codable {
    case income, expense, transfer
    
    var id: String { rawValue }
    var name: String { rawValue.capitalized.localized }
}
