// Month.swift

import SwiftUI

enum Month: String, CaseIterable, Identifiable {
    case january, february, march, april, may, june, july, august, september, october, november, december
    
    var id: String { rawValue }
    var shortCode: String { String(rawValue.prefix(3)) }
    var firstLetter: String { rawValue.first?.uppercased() ?? "" }
    
    static func from(_ number: Int) -> Month {
        return switch number {
            case 1: .january
            case 2: .february
            case 3: .march
            case 4: .april
            case 5: .may
            case 6: .june
            case 7: .july
            case 8: .august
            case 9: .september
            case 10: .october
            case 11: .november
            case 12: .december
            default: .december
        }
    }
    
    var number: Int {
        switch self {
            case .january: 1
            case .february: 2
            case .march: 3
            case .april: 4
            case .may: 5
            case .june: 6
            case .july: 7
            case .august: 8
            case .september: 9
            case .october: 10
            case .november: 11
            case .december: 12
        }
    }
}
