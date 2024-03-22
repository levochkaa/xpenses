// Picker.swift

import SwiftUI

extension Picker where Label == Text {
    init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) {
        self.init("", selection: selection, content: content)
    }
}
