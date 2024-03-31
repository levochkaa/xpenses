// NumberFormatter.swift

import Foundation

extension NumberFormatter {
    static var transaction: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = " "
        formatter.decimalSeparator = "."
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        formatter.usesGroupingSeparator = true
        return formatter
    }()
    
    func string(from double: Double, code: String) -> String {
        var string = ""
        string.append(self.string(from: .init(value: double)) ?? "")
        string.append(" ")
        string.append(code)
        return string
    }
}
