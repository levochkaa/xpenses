// AppLock.swift

import CryptoKit
import LocalAuthentication
import Observation
import Security
import SwiftUI

// MARK: - AppLock

/// The optional lock: when it is on, the app asks for its own passcode, or Face ID or Touch ID first, as it launches
/// and stays unlocked until its process ends.
@MainActor @Observable final class AppLock {
    static let shared = AppLock()
    static let length = 4

    private static let enabledKey = "appLock"
    private static let biometricsKey = "appLock.biometrics"

    /// Per device, in the App Group defaults; the passcode is in this device's keychain.
    private(set) var isEnabled: Bool {
        didSet { UserDefaults.shared.set(isEnabled, forKey: Self.enabledKey) }
    }

    /// Face ID or Touch ID before the passcode.
    private(set) var usesBiometrics: Bool {
        didSet { UserDefaults.shared.set(usesBiometrics, forKey: Self.biometricsKey) }
    }

    private(set) var isUnlocked = false
    private(set) var isAuthenticating = false

    var isLocked: Bool { isEnabled && !isUnlocked }

    /// Face ID, Touch ID or Optic ID when this iPhone has them enrolled and allowed.
    var biometry: Biometry? {
        let context = LAContext()
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else { return nil }
        return switch context.biometryType {
        case .faceID: .faceID
        case .touchID: .touchID
        case .opticID: .opticID
        default: nil
        }
    }

    /// Biometrics the lock screen offers now.
    var unlockBiometry: Biometry? { usesBiometrics ? biometry : nil }

    /// A forgotten passcode gives way to the iPhone's own; without one there is nothing to recover with.
    var canRecover: Bool { LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) }

    private init() {
        let defaults = UserDefaults.shared
        self.isEnabled = defaults.bool(forKey: Self.enabledKey)
        self.usesBiometrics = defaults.object(forKey: Self.biometricsKey) as? Bool ?? true
        // The defaults come back from a backup to a new iPhone, the passcode doesn't: a lock nothing opens is off.
        // A keychain that is only locked (a background launch before the first unlock) keeps the lock on.
        if isEnabled, Passcode.status() == errSecItemNotFound { self.isEnabled = false }
    }

    // MARK: Unlocking

    /// True when `code` is the passcode; it unlocks the app then.
    func unlock(code: String) -> Bool {
        guard Passcode.matches(code) else { return false }
        isUnlocked = true
        return true
    }

    func unlockWithBiometrics() async {
        guard isLocked, unlockBiometry != nil else { return }
        if await authenticate(.deviceOwnerAuthenticationWithBiometrics) { isUnlocked = true }
    }

    /// The iPhone's passcode opens the app when its own is forgotten.
    func recover() async {
        guard isLocked else { return }
        if await authenticate(.deviceOwnerAuthentication) { isUnlocked = true }
    }

    // MARK: Settings

    /// Turns the lock on with `code`, or sets a new one.
    func setPasscode(_ code: String) {
        Passcode.save(code)
        isUnlocked = true
        isEnabled = true
    }

    func disable() {
        isEnabled = false
        Passcode.delete()
    }

    /// Turning biometrics on asks for them first: it brings up the system's permission and shows they work.
    func setUsesBiometrics(_ enabled: Bool) async {
        if enabled {
            guard biometry != nil, await authenticate(.deviceOwnerAuthenticationWithBiometrics) else { return }
        }
        usesBiometrics = enabled
    }

    private func authenticate(_ policy: LAPolicy) async -> Bool {
        guard !isAuthenticating else { return false }
        isAuthenticating = true
        defer { isAuthenticating = false }
        let context = LAContext()
        // The passcode pad is on screen already, so the prompt offers no "Enter Password" of its own.
        context.localizedFallbackTitle = ""
        return await (try? context.evaluatePolicy(policy, localizedReason: String(localized: "Unlock xpenses"))) ??
            false
    }
}

// MARK: AppLock.Biometry

extension AppLock {
    enum Biometry {
        case faceID, touchID, opticID

        var name: String {
            switch self {
            case .faceID: "Face ID"
            case .touchID: "Touch ID"
            case .opticID: "Optic ID"
            }
        }

        var symbol: String {
            switch self {
            case .faceID: "faceid"
            case .touchID: "touchid"
            case .opticID: "opticid"
            }
        }
    }
}

// MARK: - Passcode

/// The passcode as a salted SHA-256 in this device's keychain, readable after the first unlock since boot.
private enum Passcode {
    private static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.levochkaa.xpenses.passcode",
        kSecAttrAccount as String: "app",
    ]

    static func status() -> OSStatus {
        SecItemCopyMatching(query as CFDictionary, nil)
    }

    static func matches(_ code: String) -> Bool {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess,
              let stored = result as? Data, stored.count > 16 else { return false }
        let salt = stored.prefix(16)
        return hash(code, salt: salt) == stored.dropFirst(16)
    }

    static func save(_ code: String) {
        var salt = Data(count: 16)
        _ = salt.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }
        delete()
        var item = query
        item[kSecValueData as String] = salt + hash(code, salt: salt)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }

    static func delete() {
        SecItemDelete(query as CFDictionary)
    }

    private static func hash(_ code: String, salt: Data) -> Data {
        Data(SHA256.hash(data: salt + Data(code.utf8)))
    }
}

// MARK: - PasscodeEntry

/// The dots and the keypad of the lock screen and of setting a passcode. `onComplete` gets each full code and
/// returns whether it was taken; a refused one shakes the dots and clears.
struct PasscodeEntry<Accessory: View>: View {
    @State private var code = ""
    @State private var refusals = 0

    let title: LocalizedStringResource
    var message: LocalizedStringResource?
    var compact = false
    let onComplete: (String) -> Bool
    @ViewBuilder var accessory: Accessory

    private var keyHeight: CGFloat { compact ? 44 : 64 }

    var body: some View {
        let layout = compact
            ? AnyLayout(HStackLayout(spacing: 32))
            : AnyLayout(VStackLayout(spacing: 0))
        layout {
            VStack(spacing: 18) {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                dots
                Text(message ?? " ")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxHeight: compact ? .infinity : nil)
            if !compact { Spacer(minLength: 24) }
            keypad
                .frame(maxWidth: 320)
        }
        .sensoryFeedback(.error, trigger: refusals)
    }

    private var dots: some View {
        HStack(spacing: 18) {
            ForEach(0..<AppLock.length, id: \.self) { index in
                Circle()
                    .strokeBorder(Color.brand, lineWidth: 1.5)
                    .background(Circle().fill(index < code.count ? Color.brand : .clear))
                    .frame(width: 14, height: 14)
            }
        }
        .keyframeAnimator(initialValue: 0.0, trigger: refusals) { view, offset in
            view.offset(x: offset)
        } keyframes: { _ in
            KeyframeTrack {
                SpringKeyframe(-12, duration: 0.07)
                SpringKeyframe(10, duration: 0.07)
                SpringKeyframe(-6, duration: 0.07)
                SpringKeyframe(0, duration: 0.1)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Passcode"))
        .accessibilityValue(Text("\(code.count) of \(AppLock.length)"))
    }

    private var keypad: some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]], id: \.self) { row in
                GridRow { ForEach(row, id: \.self) { digit($0) } }
            }
            GridRow {
                // A cell even when the accessory is empty (no Face ID), or the 0 moves into its place.
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: keyHeight)
                    .overlay { accessory }
                digit("0")
                Button {
                    code = String(code.dropLast())
                } label: {
                    Image(systemName: "delete.left")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(code.isEmpty ? .tertiary : .primary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(.rect)
                }
                .frame(height: keyHeight)
                .accessibilityLabel(Text("Delete"))
                .disabled(code.isEmpty)
            }
        }
    }

    private func digit(_ key: String) -> some View {
        Button {
            guard code.count < AppLock.length else { return }
            code += key
            guard code.count == AppLock.length else { return }
            let entered = code
            // The last dot fills before the code goes.
            Task {
                try? await Task.sleep(for: .milliseconds(120))
                if !onComplete(entered) { refusals += 1 }
                code = ""
            }
        } label: {
            Text(key)
                .font(.system(size: 28, weight: .medium, design: .rounded))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: keyHeight)
                .contentShape(.rect)
        }
        .buttonStyle(KeyStyle())
    }
}

// MARK: - LockView

/// Stands in for the app while it is locked: the passcode pad, with Face ID or Touch ID asked first, by itself,
/// each time the app comes to the foreground locked.
struct LockView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var lock = AppLock.shared
    /// The system's prompt makes the scene inactive and active again; without this a cancel would ask once more.
    @State private var asked = false

    var body: some View {
        let compact = verticalSizeClass == .compact
        VStack(spacing: 0) {
            if !compact {
                AppIconView(scale: 0.8)
                    .accessibilityHidden(true)
                    .padding(.top, 48)
                    .padding(.bottom, 28)
            }
            PasscodeEntry(title: "Enter passcode", compact: compact) { code in
                lock.unlock(code: code)
            } accessory: {
                if let biometry = lock.unlockBiometry {
                    Button { Task { await lock.unlockWithBiometrics() } } label: {
                        Image(systemName: biometry.symbol)
                            .font(.system(size: 28, weight: .regular))
                            .foregroundStyle(Color.brand)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .contentShape(.rect)
                    }
                    .accessibilityLabel(Text(verbatim: biometry.name))
                }
            }
            if lock.canRecover {
                Button("Forgot passcode?") { Task { await lock.recover() } }
                    .font(.callout)
                    .padding(.top, compact ? 8 : 20)
            }
        }
        // As wide as on a phone on the unfolded iPhone Duo.
        .frame(maxWidth: compact ? 640 : 360)
        .padding(.horizontal, 24)
        .padding(.vertical, compact ? 12 : 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .disabled(lock.isAuthenticating)
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active where !asked:
                asked = true
                Task { await lock.unlockWithBiometrics() }
            case .background:
                asked = false
            default:
                break
            }
        }
    }
}

// MARK: - PasscodeSetup

/// Sets a new passcode: typed twice. `onSet` gets it once both match.
struct PasscodeSetup: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var first: String?
    @State private var mismatch = false

    let onSet: (String) -> Void

    var body: some View {
        NavigationStack {
            PasscodeEntry(
                title: first == nil ? "Enter a new passcode" : "Repeat the passcode",
                message: mismatch ? "The passcodes didn't match. Try again." : nil,
                compact: verticalSizeClass == .compact,
            ) { code in
                guard let first else {
                    first = code
                    mismatch = false
                    return true
                }
                guard code == first else {
                    self.first = nil
                    mismatch = true
                    return false
                }
                onSet(code)
                dismiss()
                return true
            } accessory: {
                Color.clear
            }
            .frame(maxWidth: 360)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Passcode")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") { dismiss() }
                }
            }
        }
    }
}
