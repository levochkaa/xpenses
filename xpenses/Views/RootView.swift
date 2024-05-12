// RootView.swift

import SwiftUI
import SwiftData

var screenSize: CGSize { UIScreen.main.bounds.size }

struct RootView: View {
    var body: some View {
        TransactionsView()
    }
}

#Preview {
    RootView()
        .modelContainer(for: models, inMemory: true)
}
