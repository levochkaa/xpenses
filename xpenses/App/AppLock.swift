// AppLock.swift

import LocalAuthentication
import Observation
import SwiftUI

// MARK: - AppLock

/// The optional lock: when it is on, the app asks for Face ID, Touch ID or the iPhone passcode as it launches and
/// stays unlocked until its process ends.
@MainActor @Observable final class AppLock {
    static let shared = AppLock()

    private static let key = "appLock"

    /// Per device, in the App Group defaults: a lock turned on on one iPhone doesn't lock another.
    private(set) var isEnabled: Bool {
        didSet { UserDefaults.shared.set(isEnabled, forKey: Self.key) }
    }

    private(set) var isUnlocked = false
    private(set) var isAuthenticating = false

    var isLocked: Bool { isEnabled && !isUnlocked }

    /// What unlocks the app on this iPhone. Biometrics the user turned off or denied leave the passcode.
    var method: Method {
        let context = LAContext()
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else { return .passcode }
        return switch context.biometryType {
        case .faceID: .faceID
        case .touchID: .touchID
        case .opticID: .opticID
        default: .passcode
        }
    }

    /// False without a passcode on the iPhone: nothing could unlock the app then.
    var canLock: Bool { LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) }

    private init() {
        self.isEnabled = UserDefaults.shared.bool(forKey: Self.key)
    }

    func unlock() async {
        guard isLocked, !isAuthenticating else { return }
        // A passcode removed after the lock was turned on leaves nothing to ask for, so it doesn't keep the user out.
        guard canLock else {
            isUnlocked = true
            return
        }
        if await authenticate(String(localized: "Unlock xpenses")) { isUnlocked = true }
    }

    /// Turning the lock on asks first, so it is known to work before it can keep the user out.
    func setEnabled(_ enabled: Bool) async {
        if enabled {
            guard canLock, await authenticate(String(localized: "Lock xpenses")) else { return }
            isUnlocked = true
        }
        isEnabled = enabled
    }

    private func authenticate(_ reason: String) async -> Bool {
        isAuthenticating = true
        defer { isAuthenticating = false }
        return await (try? LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)) ?? false
    }
}

// MARK: AppLock.Method

extension AppLock {
    enum Method {
        case faceID, touchID, opticID, passcode

        var symbol: String {
            switch self {
            case .faceID: "faceid"
            case .touchID: "touchid"
            case .opticID: "opticid"
            case .passcode: "lock.fill"
            }
        }

        var lockTitle: LocalizedStringResource {
            switch self {
            case .faceID: "Lock with \("Face ID")"
            case .touchID: "Lock with \("Touch ID")"
            case .opticID: "Lock with \("Optic ID")"
            case .passcode: "Lock with passcode"
            }
        }

        var unlockTitle: LocalizedStringResource {
            switch self {
            case .faceID: "Unlock with \("Face ID")"
            case .touchID: "Unlock with \("Touch ID")"
            case .opticID: "Unlock with \("Optic ID")"
            case .passcode: "Unlock with passcode"
            }
        }
    }
}

// MARK: - LockView

/// Stands in for the app while it is locked. It repeats the launch screen, so a locked launch shows no jump, and
/// asks to unlock each time the app comes to the foreground locked.
struct LockView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var lock = AppLock.shared
    /// The system's prompt makes the scene inactive and active again; without this a cancel would ask once more.
    @State private var asked = false

    var body: some View {
        let method = lock.method
        ZStack {
            Color(.launchBackground)
                .ignoresSafeArea()
            Image(.launchScreenIcon)
                .ignoresSafeArea()
                .accessibilityHidden(true)
            VStack {
                Spacer()
                Button { Task { await lock.unlock() } } label: {
                    Label { Text(method.unlockTitle) } icon: { Image(systemName: method.symbol) }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                }
                .buttonStyle(.glassProminent)
                // White text on the dark theme's light ink reads poorly; the fill ink holds 7.87:1 in both.
                .tint(.brandFill)
                .disabled(lock.isAuthenticating)
                // As wide as on a phone on the unfolded iPhone Duo.
                .frame(maxWidth: 440)
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active where !asked:
                asked = true
                Task { await lock.unlock() }
            case .background:
                asked = false
            default:
                break
            }
        }
    }
}
