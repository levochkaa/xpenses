// CategoryIconView.swift

import SwiftUI

struct CategoryIconView: View {
    private let systemImage: String
    private let color: Color?
    
    init(systemImage: String, color: Color? = nil) {
        self.systemImage = systemImage
        self.color = color
    }
    
    init(icon: CategoryIcon, color: Color? = nil) {
        self.systemImage = icon.image
        self.color = color
    }
    
    var body: some View {
        Image(systemName: systemImage)
            .resizable()
            .scaledToFit()
            .foregroundStyle(color ?? .primary)
            .frame(width: 32, height: 32)
            .bold()
    }
}
