// Date.swift

import Foundation

extension Date {
    func decreasingDays(_ days: Int) -> Date {
        calendar.date(byAdding: .day, value: -days, to: self) ?? self
    }
}
