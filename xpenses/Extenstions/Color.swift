// Color.swift

import SwiftUI

extension Color {
    var components: ColorComponents {
        var (red, green, blue, opacity): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        UIColor(self).getRed(&red, green: &green, blue: &blue, alpha: &opacity)
        return ColorComponents(red: red, green: green, blue: blue, opacity: opacity)
    }
    
    init(red: Int, green: Int, blue: Int, opacity: Double = 1) {
        self.init(.sRGB, red: Double(red) / 255, green: Double(green) / 255, blue: Double(blue) / 255, opacity: opacity)
    }
}
