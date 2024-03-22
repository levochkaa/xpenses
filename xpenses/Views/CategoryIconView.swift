// CategoryIconView.swift

import SwiftUI

struct CategoryIconView: View {
    let icon: CategoryIcon
    var color: Color? = nil
    
    var body: some View {
        Image(systemName: icon.image)
            .resizable()
            .scaledToFit()
            .foregroundStyle(color ?? .primary)
            .frame(width: 32, height: 32)
            .bold()
    }
}
