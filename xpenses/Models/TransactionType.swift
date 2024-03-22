// TransactionType.swift

import SwiftUI

enum TransactionType: String, Identifiable, CaseIterable, Codable {
    case expense, income
    
    var id: String { rawValue }
    var name: String { rawValue }
}
