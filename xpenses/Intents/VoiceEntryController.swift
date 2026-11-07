// VoiceEntryController.swift

import ActivityKit
import AVFoundation
import Observation
import os
import Speech
import UIKit

// MARK: - VoiceEntryController

/// Listens for a phrase like "coffee 4.50", recognizes it on the device, records the transaction and
/// mirrors every step in a Live Activity. Started by `VoiceEntryIntent` from the Action Button,
/// Shortcuts, widgets or Control Center.
@MainActor @Observable final class VoiceEntryController {
    typealias ContentState = VoiceEntryAttributes.ContentState

    enum State: Equatable {
        case idle, listening, saving
    }

    enum Failure: LocalizedError {
        case permissions
        case unavailable
        case noLiveActivity(String)

        var errorDescription: String? {
            switch self {
            case .permissions: String(localized: "Open xpenses once and allow the microphone and speech recognition.")
            case .unavailable: String(localized: "Speech recognition isn’t available right now.")
            case .noLiveActivity(let reason): String(
                    localized: "Turn on Live Activities for xpenses: iOS needs one to listen in the background. \(reason)",
                )
            }
        }
    }

    static let shared = VoiceEntryController()

    /// Stops after this much silence once speech was heard.
    private static let silence: TimeInterval = 1.6
    private static let maxDuration: TimeInterval = 20
    /// Gives up when nothing is heard for this long.
    private static let noSpeech: TimeInterval = 7
    private static let tick = Duration.milliseconds(250)

    // MARK: - Settings and permissions

    /// The language the recognizer listens in: chosen in Settings, else the device language.
    static var locale: Locale {
        if let identifier = UserDefaults.shared.string(forKey: "voice.locale"),
           !identifier.isEmpty { return Locale(identifier: identifier) }
        return Locale.current
    }

    static var hasPermissions: Bool {
        AVAudioApplication.shared.recordPermission == .granted && SFSpeechRecognizer
            .authorizationStatus() == .authorized
    }

    private(set) var state = State.idle

    private let engine = AVAudioEngine()
    private let meter = LevelMeter()
    private let log = Logger(subsystem: "com.levochkaa.xpenses", category: "voice")
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var transcript = ""
    private var isFinal = false
    private var levels = [Double]()
    private var startedAt = Date.now
    private var lastSpeech = Date.now
    private var heardSpeech = false
    private var meterTask: Task<Void, Never>?
    /// Activity isn't Sendable, so only its ID lives on the main actor.
    private var activityID: String?

    private init() {}

    @discardableResult static func requestPermissions() async -> Bool {
        let microphone = await AVAudioApplication.requestRecordPermission()
        let speech = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0 == .authorized) }
        }
        return microphone && speech
    }

    private nonisolated static func activity(_ id: String) -> Activity<VoiceEntryAttributes>? {
        Activity<VoiceEntryAttributes>.activities.first { $0.id == id }
    }

    // MARK: - Control

    func toggle() async throws {
        switch state {
        case .idle: try await start()
        case .listening: await stop()
        case .saving: break
        }
    }

    func start() async throws {
        guard state == .idle else { return }
        let foreground = UIApplication.shared.applicationState == .active
        if !Self.hasPermissions {
            guard foreground, await Self.requestPermissions() else { throw Failure.permissions }
        }
        guard let recognizer = SFSpeechRecognizer(locale: Self.locale) ?? SFSpeechRecognizer(),
              recognizer.isAvailable
        else {
            throw Failure.unavailable
        }
        await endActivities()

        startedAt = .now
        if let reason = startActivity(ContentState(phase: .listening, startedAt: startedAt)), !foreground {
            throw Failure.noLiveActivity(reason)
        }

        do {
            try activateSession()
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            request.addsPunctuation = false
            if recognizer.supportsOnDeviceRecognition { request.requiresOnDeviceRecognition = true }
            // Category and wallet names help the recognizer spell them the way the user wrote them.
            let library = Library.fetch()
            request.contextualStrings = library.categories.map(\.name.localized) + library.wallets.map(\.name.localized)

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            let meter = meter
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                request.append(buffer)
                meter.record(buffer)
            }
            engine.prepare()
            try engine.start()
            self.request = request
            task = recognizer.recognitionTask(with: request) { [weak self] result, error in
                let text = result?.bestTranscription.formattedString
                let final = result?.isFinal ?? false
                let failed = error != nil
                Task { @MainActor in self?.receive(text: text, final: final, failed: failed) }
            }
        } catch {
            log.error("start failed: \(error.localizedDescription, privacy: .public)")
            teardownAudio()
            await endActivities()
            throw error
        }

        transcript = ""
        isFinal = false
        levels = []
        heardSpeech = false
        lastSpeech = .now
        state = .listening
        meterTask = Task { await watch() }
    }

    /// Stops listening and saves what was heard. Returns at once; saving goes on in the background.
    func stop() async {
        guard state == .listening else { return }
        meterTask?.cancel()
        meterTask = nil
        request?.endAudio()
        stopEngine()
        state = .saving
        await update(ContentState(phase: .saving, startedAt: startedAt, transcript: transcript, levels: levels))
        let background = UIApplication.shared.beginBackgroundTask(withName: "voice-save")
        Task {
            // The recognizer sends its final result shortly after the audio ends.
            let deadline = Date.now.addingTimeInterval(1.5)
            while !isFinal, Date.now < deadline {
                try? await Task.sleep(for: .milliseconds(100))
            }
            await save()
            UIApplication.shared.endBackgroundTask(background)
        }
    }

    func cancel() async {
        meterTask?.cancel()
        meterTask = nil
        teardownAudio()
        state = .idle
        await endActivities()
    }

    func undo(_ id: String) async {
        if let uuid = UUID(uuidString: id),
           let transaction = Library.fetch().transactions.first(where: { $0.id == uuid })
        {
            Ledger.delete([transaction])
        }
        await endActivities()
    }

    /// Ends activities left from an earlier process.
    func endStaleActivities() async {
        guard state == .idle else { return }
        await endActivities()
    }

    // MARK: - Listening

    private func receive(text: String?, final: Bool, failed: Bool) {
        if let text, !text.isEmpty, text != transcript {
            transcript = text
            lastSpeech = .now
            heardSpeech = true
        }
        if final || failed { isFinal = true }
    }

    /// Samples the level, sends it with the transcript to the Live Activity about once a second,
    /// and stops on silence, on the time limit, or when nothing was said.
    private func watch() async {
        var ticks = 0
        while !Task.isCancelled, state == .listening {
            try? await Task.sleep(for: Self.tick)
            guard !Task.isCancelled, state == .listening else { return }
            let level = meter.takePeak()
            levels = Array((levels + [(level * 100).rounded() / 100]).suffix(ContentState.levelCount))
            if level > 0.35 { lastSpeech = .now }
            ticks += 1
            if ticks % 4 == 0 {
                await update(ContentState(
                    phase: .listening,
                    startedAt: startedAt,
                    transcript: transcript,
                    levels: levels,
                ))
            }
            let now = Date.now
            if heardSpeech, now.timeIntervalSince(lastSpeech) > Self.silence { return await stop() }
            if now.timeIntervalSince(startedAt) > Self.maxDuration { return await stop() }
            if !heardSpeech, now.timeIntervalSince(startedAt) > Self.noSpeech {
                teardownAudio()
                state = .idle
                await finish(ContentState(
                    phase: .failed,
                    startedAt: startedAt,
                    message: String(localized: "Didn’t hear anything. Try again and say something like “coffee 4.50”."),
                ))
                return
            }
        }
    }

    private func save() async {
        teardownAudio()
        let phrase = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        defer { state = .idle }
        guard !phrase.isEmpty else {
            await finish(ContentState(
                phase: .failed,
                startedAt: startedAt,
                message: String(localized: "Didn’t catch that. Try again."),
            ))
            return
        }
        let library = Library.fetch()
        guard let result = await QuickEntryParser.parse(phrase, library: library),
              let transaction = Ledger.add(result.draft)
        else {
            await finish(ContentState(
                phase: .failed,
                startedAt: startedAt,
                transcript: phrase,
                message: String(localized: "No amount in “\(phrase)”. Try “coffee 4.50”."),
            ))
            return
        }
        let updated = Library.fetch()
        let category = updated.category(transaction.categoryID)
        await finish(ContentState(
            phase: .saved,
            startedAt: startedAt,
            transcript: phrase,
            title: transaction.comment.isEmpty ? updated.title(transaction) : transaction.comment,
            amount: updated.amountText(transaction),
            symbol: category?.icon.filledImage ?? "checkmark",
            colorHex: category?.colorComponents.hex ?? 0x5B4BFF,
            transactionID: transaction.id.uuidString,
        ))
    }

    // MARK: - Audio

    /// A non-mixable session pauses music while listening. iOS refuses one to a background app, which
    /// is how the Action Button runs the intent, so then the session mixes and ducks instead.
    private func activateSession() throws {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement, options: [.allowBluetoothHFP])
            try session.setActive(true)
        } catch {
            try session.setCategory(
                .playAndRecord,
                mode: .measurement,
                options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers, .allowBluetoothHFP],
            )
            try session.setActive(true)
        }
    }

    private func stopEngine() {
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
    }

    private func teardownAudio() {
        stopEngine()
        request?.endAudio()
        task?.cancel()
        task = nil
        request = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: - Live Activity

    /// Returns the reason when the activity could not start.
    @discardableResult private func startActivity(_ state: ContentState) -> String? {
        guard ActivityAuthorizationInfo().areActivitiesEnabled
        else { return String(localized: "Live Activities are off.") }
        do {
            activityID = try Activity.request(
                attributes: VoiceEntryAttributes(),
                content: ActivityContent(state: state, staleDate: nil),
            )
            .id
            return nil
        } catch {
            log.error("Live Activity failed: \(error.localizedDescription, privacy: .public)")
            return error.localizedDescription
        }
    }

    private func update(_ state: ContentState) async {
        guard let id = activityID, let activity = Self.activity(id) else { return }
        await activity.update(ActivityContent(state: state, staleDate: nil))
    }

    /// Shows the result for a few seconds, then lets the activity go.
    private func finish(_ state: ContentState) async {
        if activityID == nil { startActivity(state) }
        guard let id = activityID, let activity = Self.activity(id) else { return }
        let content = ActivityContent(state: state, staleDate: nil)
        await activity.update(content)
        try? await Task.sleep(for: .seconds(state.phase == .saved ? 6 : 4))
        guard activityID == id else { return }
        await activity.end(content, dismissalPolicy: .after(.now + 2))
        activityID = nil
    }

    private func endActivities() async {
        activityID = nil
        for activity in Activity<VoiceEntryAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}

// MARK: - LevelMeter

/// Peak microphone level between reads, written on the audio thread.
private final class LevelMeter: @unchecked Sendable {
    private let lock = OSAllocatedUnfairLock(initialState: 0.0)

    func record(_ buffer: AVAudioPCMBuffer) {
        guard let samples = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return }
        var sum: Float = 0
        for index in 0..<Int(buffer.frameLength) {
            sum += samples[index] * samples[index]
        }
        let rms = sqrt(sum / Float(buffer.frameLength))
        // -50 dB (silence) … 0 dB → 0…1
        let level = min(max((20 * log10(max(Double(rms), 1e-7)) + 50) / 50, 0), 1)
        lock.withLock { $0 = max($0, level) }
    }

    func takePeak() -> Double {
        lock.withLock { value in
            defer { value = 0 }
            return value
        }
    }
}
