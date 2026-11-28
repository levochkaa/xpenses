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
            case .permissions: String(localized: "Open xpenses once and allow the microphone.")
            case .unavailable: String(localized: "Speech recognition isn’t available right now.")
            case .noLiveActivity(let reason): String(
                    localized: "Turn on Live Activities for xpenses: iOS needs one to listen in the background. \(reason)",
                )
            }
        }
    }

    struct Dictation: Equatable {
        let id = UUID()
        let text: String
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
    static var locale: Locale { locales[0] }

    /// Languages to listen in at once. A chosen language is used alone; on Automatic the device
    /// language and the user's next language both listen, and the phrase that parses best wins,
    /// so someone with an English iPhone can still say «кофе 250».
    static var locales: [Locale] {
        if let identifier = UserDefaults.shared.string(forKey: "voice.locale"), !identifier.isEmpty {
            return [Locale(identifier: identifier)]
        }
        let current = Locale.current
        let second = Locale.preferredLanguages
            .map { Locale(identifier: $0) }
            .first { $0.language.languageCode != current.language.languageCode }
        return [current] + (second.map { [$0] } ?? [])
    }

    /// The microphone is all the on-device recognizer needs; speech recognition authorization is
    /// asked only when a language falls back to Apple's servers.
    static var hasPermissions: Bool {
        AVAudioApplication.shared.recordPermission == .granted
    }

    private(set) var state = State.idle

    /// What was heard so far.
    private(set) var transcript = ""
    /// Listening for the overview's text field: no Live Activity, and the phrase goes to the field, not straight to
    /// the ledger.
    private(set) var dictating = false
    /// The phrase the last dictation ended with; the field takes it.
    private(set) var dictated: Dictation?

    private let engine = AVAudioEngine()
    private let meter = LevelMeter()
    private let log = Logger(subsystem: "com.levochkaa.xpenses", category: "voice")
    private var backend: (any SpeechBackend)?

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
        await AVAudioApplication.requestRecordPermission()
    }

    /// Downloads the on-device model for the voice language ahead of the first use.
    static func prepareModel() async {
        _ = try? await DictationBackend.installModel(for: locale)
    }

    private static func requestServerAuthorization() async -> Bool {
        if SFSpeechRecognizer.authorizationStatus() == .authorized { return true }
        return await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0 == .authorized) }
        }
    }

    private nonisolated static func activity(_ id: String) -> Activity<VoiceEntryAttributes>? {
        Activity<VoiceEntryAttributes>.activities.first { $0.id == id }
    }

    // MARK: - Listening

    /// Category and wallet names, so the recognizer spells them the way the user wrote them.
    private static func hints() -> [String] {
        let library = Library.fetch()
        return library.categories.map(\.name.localized) + library.wallets.map(\.name.localized)
    }

    /// Picks the transcript that reads most like a transaction: an amount first, then a category.
    /// Ties go to the first language, the device's.
    private static func best(_ candidates: [String], library: Library) -> String? {
        var best: (text: String, score: Int)?
        for text in candidates where !text.isEmpty {
            let draft = QuickEntryParser.heuristic(text, library: library)
            let score = ((draft?.amount ?? 0) > 0 ? 4 : 0) + (draft?.categoryID != nil ? 2 : 0)
            if best.map({ score > $0.score }) ?? true { best = (text, score) }
        }
        return best?.text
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
        await endActivities()

        startedAt = .now
        if !dictating, let reason = startActivity(ContentState(phase: .listening, startedAt: startedAt)), !foreground {
            throw Failure.noLiveActivity(reason)
        }

        do {
            try activateSession()
            let input = engine.inputNode
            #if DEBUG
            let debugFile = ProcessInfo.processInfo.argumentValue("-voiceFile").flatMap {
                try? AVAudioFile(forReading: URL.documentsDirectory.appendingPathComponent("speechbench/audio/\($0)"))
            }
            let format = debugFile?.processingFormat ?? input.outputFormat(forBus: 0)
            #else
            let format = input.outputFormat(forBus: 0)
            #endif
            let onText: @Sendable (String, Bool) -> Void = { [weak self] text, final in
                Task { @MainActor in self?.receive(text: text, final: final, failed: false) }
            }
            let backend: any SpeechBackend
            if let dictation = try await DictationBackend.make(
                locales: Self.locales,
                inputFormat: format,
                onText: onText,
            ) {
                backend = dictation
            } else {
                // A language the device can't transcribe goes to Apple's servers.
                guard await Self.requestServerAuthorization(),
                      let server = ServerBackend(locale: Self.locale, hints: Self.hints(), onText: onText)
                else { throw Failure.unavailable }
                backend = server
            }
            let meter = meter
            #if DEBUG
            if let debugFile {
                // Plays a recorded phrase into the recognizer instead of the microphone.
                self.backend = backend
                trace("file into \(type(of: backend)), \(debugFile.length) frames")
                Task.detached {
                    while let buffer = AVAudioPCMBuffer(pcmFormat: debugFile.processingFormat, frameCapacity: 4096),
                          (try? debugFile.read(into: buffer)) != nil, buffer.frameLength > 0
                    {
                        backend.append(buffer)
                        meter.record(buffer)
                        try? await Task.sleep(for: .milliseconds(90))
                    }
                }
                transcript = ""
                isFinal = false
                levels = []
                heardSpeech = false
                lastSpeech = .now
                state = .listening
                meterTask = Task { await watch() }
                return
            }
            #endif
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                backend.append(buffer)
                meter.record(buffer)
            }
            engine.prepare()
            try engine.start()
            self.backend = backend
            trace("listening with \(type(of: backend))")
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
        // The silence limits count from here: a permission prompt on the way may have taken a while.
        startedAt = .now
        state = .listening
        meterTask = Task { await watch() }
    }

    /// Stops listening and saves what was heard. Returns at once; saving goes on in the background.
    func stop() async {
        guard state == .listening else { return }
        meterTask?.cancel()
        meterTask = nil
        stopEngine()
        state = .saving
        await update(ContentState(phase: .saving, startedAt: startedAt, transcript: transcript, levels: levels))
        let background = UIApplication.shared.beginBackgroundTask(withName: "voice-save")
        let backend = backend
        Task {
            // The recognizer sends its final text shortly after the audio ends.
            await backend?.finish()
            await save(candidates: backend?.transcripts ?? [])
            UIApplication.shared.endBackgroundTask(background)
        }
    }

    /// Starts listening for the overview's text field.
    func dictate() async throws {
        guard state == .idle else { return }
        dictating = true
        do {
            try await start()
        } catch {
            dictating = false
            throw error
        }
    }

    func cancel() async {
        dictating = false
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

    private func trace(_ message: @autoclosure () -> String) {
        #if DEBUG
        print("voice: \(message())")
        #endif
    }

    private func receive(text: String?, final: Bool, failed: Bool) {
        trace("text \(final ? "final" : "partial"): \(text ?? "")")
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
            if level > 0.35 {
                lastSpeech = .now
                heardSpeech = true
            }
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
                dictating = false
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

    private func save(candidates: [String] = []) async {
        if let chosen = Self.best(candidates + [transcript], library: Library.fetch()) { transcript = chosen }
        trace("saving: \(transcript)")
        teardownAudio()
        let phrase = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        defer { state = .idle }
        if dictating {
            dictating = false
            dictated = Dictation(text: phrase)
            return
        }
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
            symbol: category.map { updated.symbol(of: $0).filledImage } ?? "checkmark",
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
        backend?.cancel()
        backend = nil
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

// MARK: - SpeechBackend

/// Takes microphone buffers on the audio thread and reports the text heard so far.
private protocol SpeechBackend: AnyObject, Sendable {
    func append(_ buffer: AVAudioPCMBuffer)
    /// Ends the audio and returns once the last text has been reported.
    func finish() async
    func cancel()
    /// The final text per language, after `finish()`.
    var transcripts: [String] { get }
}

// MARK: - DictationBackend

/// On-device dictation through SpeechAnalyzer: no audio leaves the iPhone, works with Siri and
/// Dictation turned off, and covers Russian and Ukrainian, which SpeechTranscriber does not.
private final class DictationBackend: SpeechBackend, @unchecked Sendable {
    private let analyzer: SpeechAnalyzer
    private let continuation: AsyncStream<AnalyzerInput>.Continuation
    private let converter: AVAudioConverter?
    private let format: AVAudioFormat
    private var results = [Task<Void, Never>]()
    private let texts = OSAllocatedUnfairLock(initialState: [Int: String]())

    var transcripts: [String] {
        texts.withLock { texts in texts.keys.sorted().compactMap { texts[$0] } }
    }

    private init(
        analyzer: SpeechAnalyzer,
        continuation: AsyncStream<AnalyzerInput>.Continuation,
        converter: AVAudioConverter?,
        format: AVAudioFormat,
    ) {
        self.analyzer = analyzer
        self.continuation = continuation
        self.converter = converter
        self.format = format
    }

    static func supportedLocale(for locale: Locale) async -> Locale? {
        let locales = await DictationTranscriber.supportedLocales
        return locales.first { $0.identifier(.bcp47) == locale.identifier(.bcp47) }
            ?? locales.first { $0.language.languageCode == locale.language.languageCode }
    }

    /// Installs the language model if it is missing. Returns the transcriber, or nil when the
    /// language isn't supported on this device.
    @discardableResult static func installModel(for locale: Locale) async throws -> DictationTranscriber? {
        guard let supported = await supportedLocale(for: locale) else { return nil }
        let transcriber = DictationTranscriber(locale: supported, preset: .progressiveShortDictation)
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
            try await request.downloadAndInstall()
        }
        return transcriber
    }

    static func make(
        locales: [Locale],
        inputFormat: AVAudioFormat,
        onText: @escaping @Sendable (String, Bool) -> Void,
    ) async throws -> DictationBackend? {
        var transcribers = [DictationTranscriber]()
        var seen = Set<String>()
        for locale in locales {
            guard let supported = await supportedLocale(for: locale),
                  seen.insert(supported.identifier(.bcp47)).inserted,
                  let transcriber = try await installModel(for: supported)
            else { continue }
            transcribers.append(transcriber)
        }
        guard !transcribers.isEmpty,
              let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: transcribers)
        else { return nil }
        let analyzer = SpeechAnalyzer(modules: transcribers)
        let (stream, continuation) = AsyncStream<AnalyzerInput>.makeStream()
        try await analyzer.start(inputSequence: stream)
        let converter = inputFormat == format ? nil : AVAudioConverter(from: inputFormat, to: format)
        let backend = DictationBackend(
            analyzer: analyzer,
            continuation: continuation,
            converter: converter,
            format: format,
        )
        let texts = backend.texts
        backend.results = transcribers.enumerated().map { index, transcriber in
            Task {
                var finalized = ""
                var latest = ""
                do {
                    for try await result in transcriber.results {
                        let text = String(result.text.characters)
                        if result.isFinal {
                            finalized += text
                            latest = finalized
                        } else {
                            latest = finalized + text
                        }
                        let trimmed = latest.trimmingCharacters(in: .whitespaces)
                        texts.withLock { $0[index] = trimmed }
                        // The live transcript shows the device language.
                        if index == 0 { onText(trimmed, false) }
                    }
                } catch {
                    #if DEBUG
                    print("voice: dictation results failed: \(error)")
                    #endif
                }
                #if DEBUG
                print("voice: language \(index) heard: \(latest)")
                #endif
                if index == 0 { onText(latest.trimmingCharacters(in: .whitespaces), true) }
            }
        }
        return backend
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        guard let converter else {
            continuation.yield(AnalyzerInput(buffer: buffer))
            return
        }
        let capacity = AVAudioFrameCount(Double(buffer.frameLength) * format.sampleRate / buffer.format.sampleRate) + 1
        guard let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return }
        var consumed = false
        converter.convert(to: output, error: nil) { _, status in
            if consumed {
                status.pointee = .noDataNow
                return nil
            }
            consumed = true
            status.pointee = .haveData
            return buffer
        }
        if output.frameLength > 0 { continuation.yield(AnalyzerInput(buffer: output)) }
    }

    func finish() async {
        continuation.finish()
        try? await analyzer.finalizeAndFinishThroughEndOfInput()
        for task in results {
            await task.value
        }
    }

    func cancel() {
        continuation.finish()
        results.forEach { $0.cancel() }
        let analyzer = analyzer
        Task { await analyzer.cancelAndFinishNow() }
    }
}

// MARK: - ServerBackend

/// Apple's server recognition, for languages the device can't transcribe.
private final class ServerBackend: SpeechBackend, @unchecked Sendable {
    private let request = SFSpeechAudioBufferRecognitionRequest()
    private var task: SFSpeechRecognitionTask?
    private let done = OSAllocatedUnfairLock(initialState: false)
    private let latest = OSAllocatedUnfairLock(initialState: "")

    var transcripts: [String] { [latest.withLock { $0 }] }

    init?(locale: Locale, hints: [String], onText: @escaping @Sendable (String, Bool) -> Void) {
        guard let recognizer = SFSpeechRecognizer(locale: locale) ?? SFSpeechRecognizer(),
              recognizer.isAvailable else { return nil }
        request.shouldReportPartialResults = true
        request.addsPunctuation = false
        request.contextualStrings = hints
        let done = done
        let latest = latest
        self.task = recognizer.recognitionTask(with: request) { result, error in
            let final = (result?.isFinal ?? false) || error != nil
            if final { done.withLock { $0 = true } }
            if let text = result?.bestTranscription.formattedString { latest.withLock { $0 = text } }
            onText(result?.bestTranscription.formattedString ?? "", final)
        }
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        request.append(buffer)
    }

    func finish() async {
        request.endAudio()
        let deadline = Date.now.addingTimeInterval(2)
        while !done.withLock({ $0 }), Date.now < deadline {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    func cancel() {
        request.endAudio()
        task?.cancel()
    }
}
