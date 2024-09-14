// AnalyticsView.swift

import SwiftUI
import Charts

struct AnalyticsView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                Text("Analytics")
                    .frame(maxWidth: .infinity)
            }
            .navigationTitle("analytics")
        }
    }
}

#Preview {
    AnalyticsView()
        .modelContainer(for: models, inMemory: true)
}
