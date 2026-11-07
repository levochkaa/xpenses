// VoiceEntry.swift

import ActivityKit
import AppIntents
import Foundation

// MARK: - VoiceEntryAttributes

/// Live Activity of a voice entry: listening → saving → saved (with Undo) or failed.
struct VoiceEntryAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        enum Phase: String, Codable, Hashable {
            case listening, saving, saved, failed
        }

        /// Level bars shown while listening.
        static let levelCount = 18

        var phase: Phase
        var startedAt: Date
        /// What the recognizer heard so far.
        var transcript: String?
        /// Recent microphone levels, 0…1, oldest first.
        var levels = [Double]()
        var title: String?
        var amount: String?
        var symbol: String?
        var colorHex: Int?
        var transactionID: String?
        var message: String?
    }
}

// MARK: - VoiceEntryIntent

/// The Action Button and widget entry point: the first run starts listening, the next one stops and
/// saves. iOS kills an AudioRecordingIntent that records without a Live Activity, and a plain
/// AudioRecordingIntent can't start one from the background, so it is also a LiveActivityIntent.
struct VoiceEntryIntent: AudioRecordingIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Add Expense by Voice"
    static let description =
        IntentDescription("Listens for something like “coffee 4.50”, then records it. Run it again to stop.")
    static let supportedModes = IntentModes.background

    init() {}

    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        try await VoiceEntryController.shared.toggle()
        #endif
        return .result()
    }
}

// MARK: - StopVoiceEntryIntent

struct StopVoiceEntryIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Stop Listening"
    static let isDiscoverable = false

    init() {}

    func perform() async -> some IntentResult {
        #if !WIDGET_EXTENSION
        await VoiceEntryController.shared.stop()
        #endif
        return .result()
    }
}

// MARK: - CancelVoiceEntryIntent

struct CancelVoiceEntryIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Cancel Voice Entry"
    static let isDiscoverable = false

    init() {}

    func perform() async -> some IntentResult {
        #if !WIDGET_EXTENSION
        await VoiceEntryController.shared.cancel()
        #endif
        return .result()
    }
}

// MARK: - UndoVoiceEntryIntent

struct UndoVoiceEntryIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Undo Voice Entry"
    static let isDiscoverable = false

    @Parameter(title: "Transaction") var transactionID: String

    init() {}

    init(transactionID: String) {
        self.transactionID = transactionID
    }

    func perform() async -> some IntentResult {
        #if !WIDGET_EXTENSION
        await VoiceEntryController.shared.undo(transactionID)
        #endif
        return .result()
    }
}
