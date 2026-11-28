// DiagnosticsLog.swift

import CloudKit
import CoreData
import CoreTransferable
import OSLog
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

// MARK: - DiagnosticsLog

/// A small log of what sync and import did, kept across launches, for the logs a user sends from Settings. It
/// holds states, counts and error codes, never amounts, names or notes. The system log keeps only the current
/// launch on iOS, so this file is what shows a failure from yesterday.
final class DiagnosticsLog: @unchecked Sendable {
    static let shared = DiagnosticsLog(
        url: URL.applicationSupportDirectory.appending(path: "diagnostics.log"),
        enabled: !Persistence.isDemo && !Persistence.isPreview,
    )

    let url: URL
    /// Past this size the oldest half goes.
    let limit: Int

    private let enabled: Bool
    private let queue = DispatchQueue(label: "xpenses.diagnostics")

    init(url: URL, limit: Int = 1024 * 1024, enabled: Bool = true) {
        self.url = url
        self.limit = limit
        self.enabled = enabled
    }

    /// An error with its domain and code, the item errors of a partial failure, and the underlying error.
    static func describe(_ error: Error) -> String {
        let error = error as NSError
        var text = "\(error.domain) \(error.code): \(error.localizedDescription)"
        if let reason = error.localizedFailureReason, !text.contains(reason) { text += " \(reason)" }
        if let items = error.userInfo[CKPartialErrorsByItemIDKey] as? [AnyHashable: Error], !items.isEmpty {
            let codes = Dictionary(grouping: items.values) { ($0 as NSError).code }
                .map { "\($0.key)×\($0.value.count)" }
                .sorted()
            text += " [items: \(codes.joined(separator: ", "))]"
            if let first = items.values.first { text += " [first: \(describe(first))]" }
        }
        if let underlying = error.userInfo[NSUnderlyingErrorKey] as? Error {
            text += " [underlying: \(describe(underlying))]"
        }
        return text
    }

    func record(_ message: String, date: Date = .now) {
        guard enabled else { return }
        let line = "\(date.formatted(.iso8601)) \(message)\n"
        queue.async { self.append(line) }
    }

    /// The log as written so far, after pending lines land.
    func contents() -> String {
        queue.sync { (try? String(contentsOf: url, encoding: .utf8)) ?? "" }
    }

    private func append(_ line: String) {
        let manager = FileManager.default
        try? manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if !manager.fileExists(atPath: url.path) { manager.createFile(atPath: url.path, contents: nil) }
        guard let handle = try? FileHandle(forWritingTo: url) else { return }
        defer { try? handle.close() }
        guard let end = try? handle.seekToEnd() else { return }
        if Int(end) + line.utf8.count > limit, let data = try? Data(contentsOf: url) {
            var kept = data.suffix(limit / 2)
            if let newline = kept.firstIndex(of: UInt8(ascii: "\n")) { kept = kept[kept.index(after: newline)...] }
            try? handle.truncate(atOffset: 0)
            try? handle.write(contentsOf: kept)
        }
        try? handle.write(contentsOf: Data(line.utf8))
    }
}

// MARK: - DiagnosticLogs

/// The `.log` file a user shares or mails: the device, the iCloud state, how many records the store holds, the log,
/// and this launch's sync messages from the system log.
struct DiagnosticLogs: Transferable {
    static let fileName = "xpenses.log"

    static var transferRepresentation: some TransferRepresentation {
        // A file named `.log` but typed as plain text: typed `.log`, the share sheet drops Save to Files and most apps.
        FileRepresentation(exportedContentType: .plainText) { _ in
            let url = URL.temporaryDirectory.appending(path: fileName)
            try await Data(text().utf8).write(to: url)
            return SentTransferredFile(url)
        }
    }

    private static var machine: String {
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }

    @MainActor static func text() async -> String {
        let sync = CloudSync.shared
        await sync.refresh()
        let context = Persistence.context
        func count<Model: PersistentModel>(_: Model.Type) -> String {
            (try? context.fetchCount(FetchDescriptor<Model>())).map(String.init) ?? "?"
        }
        let device = UIDevice.current
        var lines = [
            "xpenses \(Bundle.appVersion) (\(Bundle.buildVersion))",
            "\(device.systemName) \(device.systemVersion), \(machine), \(Locale.current.identifier)",
            "Generated: \(Date.now.formatted(.iso8601))",
            "xpenses+: \(Store.shared.isSubscribed)",
            "iCloud: \(sync.state), account \(sync.account.map(CloudSync.name) ?? "unknown")",
            "Last sync: \(sync.lastSync?.formatted(.iso8601) ?? "never")",
            "Running sync events: \(sync.running.count)",
            "Records: wallets \(count(Wallet.self)), transactions \(count(WalletTransaction.self)), "
                + "categories \(count(Category.self)), currencies \(count(DynamicCurrency.self)), "
                + "icons \(count(DynamicWalletIcon.self))",
            "Key-value store: \(NSUbiquitousKeyValueStore.default.dictionaryRepresentation.count) keys",
            "",
            "== Log ==",
            DiagnosticsLog.shared.contents(),
            "== System log, this launch ==",
        ]
        lines += systemLog()
        return lines.joined(separator: "\n")
    }

    /// Core Data's CloudKit mirroring and CloudKit itself, from this process only: what iOS lets an app read.
    private static func systemLog() -> [String] {
        guard let store = try? OSLogStore(scope: .currentProcessIdentifier) else { return ["unavailable"] }
        let predicate = NSPredicate(
            format: "subsystem BEGINSWITH 'com.apple.coredata' OR subsystem BEGINSWITH 'com.apple.cloudkit' "
                + "OR subsystem == 'com.levochkaa.xpenses'",
        )
        guard let entries = try? store.getEntries(matching: predicate) else { return ["unavailable"] }
        let lines = entries.compactMap { entry -> String? in
            guard let entry = entry as? OSLogEntryLog else { return nil }
            return "\(entry.date.formatted(.iso8601)) [\(entry.subsystem)/\(entry.category)] \(entry.composedMessage)"
        }
        return Array(lines.suffix(1500))
    }
}
