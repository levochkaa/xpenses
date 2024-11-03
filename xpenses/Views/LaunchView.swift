// LaunchView.swift

import SwiftUI

struct LaunchView: View {
    var body: some View {
        Color.clear
            .overlay {
                AppIconView(scale: 2)
            }
            .ignoresSafeArea()
    }
}

struct FirstLaunchView: View {
    @AppStorage("firstLaunchViewShown", store: .shared) private var firstLaunchViewShown = false
    @Environment(\.modelActor) private var modelActor
    @State private var dataStore: DataStore = .shared
    @State private var isLoading = false
    
    var body: some View {
        VStack(spacing: 10) {
            AppIconView(scale: 2)
                .padding(.bottom)
            
            Text("Welcome to xpenses")
                .multilineTextAlignment(.center)
                .font(.largeTitle)
                .bold()
            
            Text("Simple. Fast. Secure.")
                .font(.headline)
            
            Button("Add example transactions") {
                isLoading = true
                Task.main {
                    await modelActor.addDefaultData()
                    await modelActor.addExampleTransactions()
                    dataStore.example = true
                    isLoading = false
                    firstLaunchViewShown = true
                }
            }
            .disabled(isLoading)
            .animation(.default, value: isLoading)
            .buttonStyle(.borderedProminent)
            .padding(.top)
        }
    }
}

#Preview {
    FirstLaunchView()
        .modelContainer(for: models, inMemory: true)
}
