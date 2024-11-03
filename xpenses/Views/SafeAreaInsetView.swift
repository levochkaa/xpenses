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
                Button("remove example transactions") {
                    isLoading = true
                    Task.main(priority: .high) {
                        await modelActor.removeExampleTransactions()
                        isLoading = false
                        dataStore.example = false
                    }
                }
                .disabled(isLoading)
                .animation(.default, value: isLoading)
                .bold()
                .frame(maxWidth: .infinity)
                .padding(.vertical)
                .background(.bar)
            } else if !isSubscribed {
                Button("subscribe to xpenses+") {
                    Navigation.shared.present(.paywall)
                }
                .bold()
                .frame(maxWidth: .infinity)
                .padding(.vertical)
                .background(.bar)
            }
        }
    }
}
