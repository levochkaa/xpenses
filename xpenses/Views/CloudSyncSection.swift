// CloudSyncSection.swift

import SwiftUI

// MARK: - CloudSyncSection

/// The iCloud row in Settings, with its advice as the section footer.
struct CloudSyncSection: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var sync = CloudSync.shared

    private var problem: Bool {
        switch sync.state {
        case .checking,
             .synced,
             .syncing: false
        default: true
        }
    }

    private var symbol: String {
        switch sync.state {
        case .checking,
             .synced,
             .syncing: "icloud.fill"
        case .offline: "icloud.slash.fill"
        default: "exclamationmark.icloud.fill"
        }
    }

    private var tint: Color { problem ? .expense : Color(hex: 0x3B82F6) }

    private var status: String {
        switch sync.state {
        case .checking: String(localized: "Checking")
        case .syncing: String(localized: "Syncing")
        case .synced(let date?):
            Calendar.current.isDateInToday(date)
                ? date.formatted(date: .omitted, time: .shortened)
                : date.formatted(.dateTime.day().month())
        case .synced(nil): String(localized: "On")
        case .noAccount: String(localized: "Off")
        case .restricted: String(localized: "Restricted")
        case .unavailable: String(localized: "Needs attention")
        case .storageFull: String(localized: "iCloud is full")
        case .offline: String(localized: "Offline")
        case .failed: String(localized: "Error")
        }
    }

    private var advice: String {
        switch sync.state {
        case .checking,
             .synced,
             .syncing:
            String(
                localized: "Your data syncs to every iPhone and iPad signed in to the same Apple Account, with xpenses installed. No sign-in needed in the app.",
            )
        case .noAccount:
            String(
                localized: "xpenses can't reach iCloud, so your data stays on this device. Sign in to iCloud in Settings, then open Settings → your name → iCloud and turn on xpenses in the list of apps that use iCloud.",
            )
        case .restricted:
            String(
                localized: "iCloud is restricted on this device by Screen Time or a device profile, so your data stays on this device.",
            )
        case .unavailable:
            String(
                localized: "iCloud needs your attention: open Settings → your name and follow what it asks, such as confirming your password.",
            )
        case .storageFull:
            String(
                localized: "Your iCloud storage is full, so new changes stay on this device. Free up space or get more storage in Settings → your name → iCloud.",
            )
        case .offline:
            String(localized: "No connection to iCloud right now. Changes sync when the device is back online.")
        case .failed(let message):
            String(localized: "Sync stopped with an error: \(message)")
        }
    }

    var body: some View {
        Section {
            HStack(spacing: 12) {
                SymbolTile(symbol: symbol, color: tint, size: 30)
                Text(verbatim: "iCloud")
                    .foregroundStyle(.primary)
                Spacer()
                if sync.state == .syncing || sync.state == .checking {
                    ProgressView()
                }
                Text(status)
                    .foregroundStyle(problem ? Color.expense : .secondary)
                    .multilineTextAlignment(.trailing)
            }
            .accessibilityElement(children: .combine)
            if problem {
                ShareLogsButton { preparing in
                    HStack(spacing: 12) {
                        SymbolTile(symbol: "doc.text.magnifyingglass", color: .gray, size: 30)
                        Text("Share logs")
                            .foregroundStyle(.primary)
                        Spacer()
                        if preparing { ProgressView() }
                    }
                }
            }
        } footer: {
            Text(advice)
        }
        .task { await sync.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await sync.refresh() } }
        }
    }
}
