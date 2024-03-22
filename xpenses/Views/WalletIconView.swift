// WalletIconView.swift

import SwiftUI
import SwiftData

struct WalletIconView: View {
    let icon: WalletIcon
    
    var body: some View {
        Image(icon.image)
            .resizable()
            .scaledToFit()
            .frame(width: 32, height: 32)
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
