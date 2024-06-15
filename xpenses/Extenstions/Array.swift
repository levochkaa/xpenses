// Array.swift

extension Array where Element: CaseIterable {
    static var allCases: Element.AllCases { Element.allCases }
}
