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
    @Environment(\.colorScheme) private var colorScheme
    @State private var dataStore: DataStore = .shared
    @State private var isLoading = false
    @State private var step: OnboardingStep = .intro

    var body: some View {
        VStack(spacing: 16) {
            TabView(selection: $step) {
                ForEach(OnboardingStep.allCases) { step in
                    VStack(spacing: 40) {
                        Image(step.image)
                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                        Text(step.text)
                            .multilineTextAlignment(.center)
                    }
                    .tag(step)
                    .padding(.horizontal, 50)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .overlay {
                let color: Color = colorScheme == .dark ? .black : .white
                LinearGradient(stops: [
                    .init(color: color.opacity(1), location: 0),
                    .init(color: color.opacity(0), location: 0.05),
                    .init(color: color.opacity(0), location: 0.95),
                    .init(color: color.opacity(1), location: 1),
                ], startPoint: .leading, endPoint: .trailing)
                    .allowsHitTesting(false)
            }

            HStack(spacing: 8) {
                ForEach(OnboardingStep.allCases) { step in
                    Circle()
                        .fill(Color(hex: 0xA5A5A5).opacity(self.step == step ? 1 : 0.3))
                        .frame(width: 8, height: 8)
                }
            }
            .padding(10)

            Button {
                let index = OnboardingStep.allCases.firstIndex(of: step) ?? 0
                let newIndex = index + 1
                if newIndex < OnboardingStep.allCases.count {
                    withAnimation {
                        step = OnboardingStep.allCases[newIndex]
                    }
                } else {
                    isLoading = true
                    Task.main {
                        await modelActor.addDefaultData()
                        await modelActor.addExampleTransactions()
                        dataStore.example = true
                        isLoading = false
                        firstLaunchViewShown = true
                    }
                }
            } label: {
                Text(step == OnboardingStep.allCases.last ? "Start" : "Next")
                    .foregroundStyle(.white)
                    .font(.system(.body, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 57)
                    .background(Color.accentColor)
                    .clipShape(.rect(cornerRadius: 12))
            }
            .disabled(isLoading)
            .padding(.horizontal)
        }
    }
}

enum OnboardingStep: String, CaseIterable, Identifiable {
    case intro
    case transactions
    case analytics
    case wallets

    var id: String { rawValue }

    var image: String {
        switch self {
        case .intro: "onboarding/logo"
        case .transactions: "onboarding/transactions"
        case .analytics: "onboarding/analytics"
        case .wallets: "onboarding/wallets"
        }
    }

    var text: String {
        switch self {
        case .intro: """
            Welcome to xpenses, a friendly app for tracking your income and expenses.

            Manage your finances — simply, quickly, and securely.
            """
        case .transactions: """
            Add transactions: choose a category, set the date, and leave a comment.
            """
        case .analytics: """
            Analyze your data and reports for any time period that works for you.
            """
        case .wallets: """
            Create unlimited wallets and view transactions in multiple currencies that suit your needs.
            """
        }
    }
}

#Preview {
    FirstLaunchView()
        .modelContainer(for: models, inMemory: true)
}
