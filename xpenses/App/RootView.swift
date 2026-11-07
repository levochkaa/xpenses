// RootView.swift

import SwiftData
import SwiftUI

// MARK: - RootView

struct RootView: View {
    @AppStorage("firstLaunchViewShown", store: .shared) private var onboarded = false
    @AppStorage("colorScheme", store: .shared) private var scheme = AppColorScheme.automatic

    var body: some View {
        ZStack {
            #if DEBUG
            if let scene = MarketingScene.requested {
                MarketingScene(kind: scene)
            } else {
                content
            }
            #else
            content
            #endif
        }
        .animation(.smooth(duration: 0.4), value: onboarded)
        .preferredColorScheme(scheme.colorScheme)
        .tint(.brand)
    }

    private var content: some View {
        ZStack {
            if onboarded || Persistence.isDemo {
                MainView()
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
    }
}

// MARK: - AppColorScheme

enum AppColorScheme: String, CaseIterable, Identifiable {
    case automatic, light, dark

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .automatic: "Automatic"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .automatic: nil
        case .light: .light
        case .dark: .dark
        }
    }
}
