// WalletIconView.swift

import SwiftUI
import SwiftData

struct WalletIconView: View {
    let icon: DynamicWalletIcon
    
    var body: some View {
        icon.image
            .resizable()
            .scaledToFit()
            .frame(width: 32, height: 32)
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
