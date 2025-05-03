// If.swift

import SwiftUI

struct If<TrueView: View, FalseView: View>: View {
    let condition: Bool
    let trueView: () -> TrueView
    let falseView: () -> FalseView
    
    init(
        _ condition: Bool,
        @ViewBuilder _ trueView: @escaping () -> TrueView,
        @ViewBuilder else falseView: @escaping () -> FalseView
    ) {
        self.condition = condition
        self.trueView = trueView
        self.falseView = falseView
    }
    
    var body: some View {
        ZStack {
            if condition {
                trueView()
            } else {
                falseView()
            }
        }
    }
}
