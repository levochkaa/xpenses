// RootView.swift

import SwiftData
import SwiftUI

// MARK: - RootView

struct RootView: View {
    @AppStorage("firstLaunchViewShown", store: .shared) private var onboarded = false
    @AppStorage("colorScheme", store: .shared) private var scheme = AppColorScheme.automatic
    @State private var lock = AppLock.shared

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
        .animation(.smooth(duration: 0.4), value: lock.isLocked)
        // Here and not in `MainView`, which a locked launch doesn't build: a widget's link opens its screen once
        // the app is unlocked.
        .onOpenURL { url in
            if let link = DeepLink(url: url) { Router.shared.open(link) }
        }
        .preferredColorScheme(scheme.colorScheme)
        .tint(.brand)
    }

    private var content: some View {
        ZStack {
            if lock.isLocked {
                LockView()
                    .transition(.opacity)
            } else if onboarded || Persistence.isDemo {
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
