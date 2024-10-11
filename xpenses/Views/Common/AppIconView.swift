// AppIconView.swift

import SwiftUI

struct AppIconView: View {
    var scale: CGFloat = 1
    
    var body: some View {
        Image(.icon)
            .resizable()
            .scaledToFit()
            .frame(width: 80 * scale, height: 80 * scale)
            .clipShape(.rect(cornerRadius: 20 * scale))
    }
}

#Preview {
    AppIconView()
}
