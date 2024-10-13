// Date.swift

import SwiftUI

extension Date {
    func decreasingDays(_ days: Int) -> Date {
        addingTimeInterval(-TimeInterval(days * 60 * 60 * 24))
    }
}
