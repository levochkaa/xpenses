// Color.swift

import SwiftUI

extension Color {
    var components: ColorComponents {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var opacity: CGFloat = 0
        UIColor(self).getRed(&red, green: &green, blue: &blue, alpha: &opacity)
        return ColorComponents(red: red, green: green, blue: blue, opacity: opacity)
    }
}
