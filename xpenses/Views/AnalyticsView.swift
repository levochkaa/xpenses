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
            .overlay(alignment: .bottomTrailing) {
                Button {
                    dismiss()
                } label: {
                    Circle()
                        .frame(width: 58, height: 58)
                        .overlay {
                            Image(systemName: "xmark")
                                .bold()
                                .font(.title)
                                .foregroundStyle(.white)
                        }
                }
                .padding()
            }
        }
    }
}

#Preview {
    AnalyticsView()
        .modelContainer(for: models, inMemory: true)
}
