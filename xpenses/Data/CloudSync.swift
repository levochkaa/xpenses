// CloudSync.swift

import CloudKit
import CoreData
import Observation
import SwiftUI

// MARK: - CloudSync

/// What the app knows about its iCloud sync, for the row in Settings: the account as CloudKit sees it and the last
/// setup, import or export SwiftData ran. CloudKit tells no iCloud account and iCloud turned off for xpenses apart
/// only as "no account", so both get the same advice.
@MainActor @Observable final class CloudSync {
    enum State: Equatable {
        case checking
        case syncing
        case synced(Date?)
        /// No iCloud account, or iCloud is off for xpenses.
        case noAccount
        case restricted
        /// The account needs the user's attention, such as a password to confirm.
        case unavailable
        case storageFull
        case offline
        case failed(String)
    }

    static let shared = CloudSync()

    private static let lastSyncKey = "cloud.lastSync"

    /// Off in demo runs, previews and unit tests: the tests' host app is unsigned, and `CKContainer` throws
    /// without the iCloud entitlement.
    private static let isEnabled = !Persistence.isDemo && !Persistence.isPreview
        && ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil

    private(set) var account: CKAccountStatus?
    private(set) var running = Set<UUID>()
    private(set) var lastSync: Date? = UserDefaults.shared.object(forKey: lastSyncKey) as? Date
    private(set) var problem: State?

    var state: State {
        switch account {
        case nil: return .checking
        case .noAccount: return .noAccount
        case .restricted: return .restricted
        case .temporarilyUnavailable: return .unavailable
        case .couldNotDetermine: return problem ?? .offline
        default: break
        }
        if let problem { return problem }
        return running.isEmpty ? .synced(lastSync) : .syncing
    }

    private init() {
        guard Self.isEnabled else {
            self.account = .available
            return
        }
        NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification,
            object: nil,
            queue: .main,
        ) { notification in
            guard let event = notification.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                as? NSPersistentCloudKitContainer.Event
            else { return }
            let id = event.identifier
            let finished = event.endDate
            let succeeded = event.succeeded
            let problem = event.error.map(Self.problem)
            MainActor.assumeIsolated {
                CloudSync.shared.record(id: id, finished: finished, succeeded: succeeded, problem: problem)
            }
        }
        NotificationCenter.default.addObserver(forName: .CKAccountChanged, object: nil, queue: .main) { _ in
            Task { @MainActor in await CloudSync.shared.refresh() }
        }
    }

    /// A sync error as the row names it. A full iCloud comes as a partial failure whose items are over quota, and
    /// sometimes as a partial failure with no items at all.
    nonisolated static func problem(_ error: Error) -> State {
        let error = error as NSError
        guard error.domain == CKErrorDomain else {
            if let underlying = error.userInfo[NSUnderlyingErrorKey] as? Error { return problem(underlying) }
            return .failed(error.localizedDescription)
        }
        switch CKError.Code(rawValue: error.code) {
        case .quotaExceeded: return .storageFull
        case .networkFailure,
             .networkUnavailable,
             .requestRateLimited,
             .serviceUnavailable,
             .zoneBusy:
            return .offline
        case .notAuthenticated: return .noAccount
        case .managedAccountRestricted: return .restricted
        case .accountTemporarilyUnavailable: return .unavailable
        case .partialFailure:
            let items = (error.userInfo[CKPartialErrorsByItemIDKey] as? [AnyHashable: Error] ?? [:]).values
            if items.isEmpty { return .storageFull }
            let codes = items.map { ($0 as NSError).code }
            if codes.contains(CKError.Code.quotaExceeded.rawValue) { return .storageFull }
            return items.first.map(problem) ?? .failed(error.localizedDescription)
        default: return .failed(error.localizedDescription)
        }
    }

    /// Starts listening before SwiftData's first sync events, from app launch.
    func start() {
        Task { await refresh() }
    }

    func refresh() async {
        guard Self.isEnabled else { return }
        account = try? await CKContainer(identifier: "iCloud.xpenses").accountStatus()
        if account == nil { account = .couldNotDetermine }
    }

    private func record(id: UUID, finished: Date?, succeeded: Bool, problem: State?) {
        guard let finished else {
            running.insert(id)
            return
        }
        running.remove(id)
        if succeeded {
            self.problem = nil
            lastSync = finished
            UserDefaults.shared.set(finished, forKey: Self.lastSyncKey)
        } else if let problem {
            self.problem = problem
        }
        if problem == .noAccount { Task { await refresh() } }
    }
}
