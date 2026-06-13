// SafeAreaInsetView.swift

import SwiftUI

struct SafeAreaInsetView: View {
    @State private var isLoading = false
    @AppStorage("firstTimeTransactionsViewOpen", store: .shared) private var firstTimeTransactionsViewOpen = false
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    @State private var store: Store = .shared
    private var isSubscribed: Bool { store.isSubscribed }

    var body: some View {
        ZStack {
            if !firstTimeTransactionsViewOpen {
                wrapped {
                    VStack(alignment: .leading, spacing: 24) {
                        Text("""
                        To help you get started, we’ve added some example transactions. 
                        Feel free to delete them whenever you're ready.
                        """)
                        HStack(spacing: 12) {
                            Button {
                                deleteExampleTransactions()
                            } label: {
                                Text("Delete Now")
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background(Color.accentColor.background(.ultraThinMaterial))
                                    .foregroundStyle(Color.white)
                                    .clipShape(.rect(cornerRadius: 8))
                            }
                            Button {
                                withAnimation {
                                    firstTimeTransactionsViewOpen = true
                                }
                            } label: {
                                Text("OK")
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background(.white)
                                    .foregroundStyle(Color.accentColor)
                                    .clipShape(.rect(cornerRadius: 8))
                            }
                        }
                    }
                }
            } else if dataStore.example {
                wrapped {
                    Button("Delete Example Transactions") {
                        deleteExampleTransactions()
                    }
                    .foregroundStyle(Color.white)
                }
            }
        }
        .disabled(isLoading)
        .animation(.default, value: isLoading)
        .padding(.horizontal)
        .padding(.bottom, 10)
    }

    private func deleteExampleTransactions() {
        isLoading = true
        Task.main(priority: .high) {
            await modelActor.removeExampleTransactions()
            isLoading = false
            withAnimation {
                dataStore.example = false
                firstTimeTransactionsViewOpen = true
            }
        }
    }

    private func wrapped(@ViewBuilder _ content: () -> some View) -> some View {
        content()
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.accentColor.background(.ultraThinMaterial))
            .clipShape(.rect(cornerRadius: 12))
    }
}
