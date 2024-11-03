// SafeAreaInsetView.swift

import SwiftUI

struct SafeAreaInsetView: View {
    @State private var isLoading = false
    
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }
    
    var body: some View {
        ZStack {
            if dataStore.example {
                wrapped {
                    Button("Remove example transactions") {
                        isLoading = true
                        Task.main(priority: .high) {
                            await modelActor.removeExampleTransactions()
                            isLoading = false
                            dataStore.example = false
                        }
                    }
                    .disabled(isLoading)
                    .animation(.default, value: isLoading)
                }
            } else if !isSubscribed {
                wrapped {
                    Button("Subscribe to xpenses+") {
                        Navigation.shared.present(.paywall)
                    }
                }
            }
        }
        .padding(.bottom, 1)
    }
    
    private func wrapped(@ViewBuilder _ content: () -> some View) -> some View {
        content()
            .bold()
            .frame(maxWidth: .infinity)
            .padding(.vertical)
            .background(.ultraThinMaterial)
            .clipShape(.rect(cornerRadius: 30))
            .padding(.horizontal)
            .padding(.bottom, 5)
    }
}
