// SpeechBench.swift

#if DEBUG
import AVFoundation
import Foundation
import Speech

// Compares speech engines on recorded phrases: `-speechBench` reads Documents/speechbench/
// (phrases.txt and audio/*.aiff) and writes results.txt next to them.

private struct Phrase { let id: String
let text: String
let locale: Locale
let url: URL
}

private func phrases() -> [Phrase] {
    let base = URL.documentsDirectory.appendingPathComponent("speechbench")
    let lines = try! String(contentsOf: base.appendingPathComponent("phrases.txt"), encoding: .utf8)
        .split(separator: "\n")
    return lines.map { line in
        let parts = line.split(separator: "|", maxSplits: 1).map(String.init)
        let locale = Locale(identifier: parts[0].hasPrefix("ru") ? "ru-RU" : "en-US")
        return Phrase(
            id: parts[0],
            text: parts[1],
            locale: locale,
            url: base.appendingPathComponent("audio/\(parts[0]).aiff"),
        )
    }
}

private func sf(_ phrase: Phrase, onDevice: Bool) async -> (String, Double) {
    guard let recognizer = SFSpeechRecognizer(locale: phrase.locale) else { return ("no recognizer", 0) }
    if onDevice, !recognizer.supportsOnDeviceRecognition { return ("on-device unsupported", 0) }
    let request = SFSpeechURLRecognitionRequest(url: phrase.url)
    request.requiresOnDeviceRecognition = onDevice
    request.addsPunctuation = false
    let start = Date()
    return await withCheckedContinuation { continuation in
        var done = false
        recognizer.recognitionTask(with: request) { result, error in
            guard !done else { return }
            if let result, result.isFinal {
                done = true
                continuation.resume(returning: (
                    result.bestTranscription.formattedString,
                    Date().timeIntervalSince(start),
                ))
            } else if let error {
                done = true
                continuation.resume(returning: (
                    "error: \(error.localizedDescription)",
                    Date().timeIntervalSince(start),
                ))
            }
        }
    }
}

private func analyzer(_ phrase: Phrase, dictation: Bool) async -> (String, Double) {
    do {
        let module: any SpeechModule
        if dictation {
            module = DictationTranscriber(locale: phrase.locale, preset: .phrase)
        } else {
            guard await SpeechTranscriber.supportedLocales
                .contains(where: { $0.identifier(.bcp47) == phrase.locale.identifier(.bcp47) })
            else {
                return ("locale unsupported", 0)
            }
            module = SpeechTranscriber(locale: phrase.locale, preset: .transcription)
        }
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
            try await request.downloadAndInstall()
        }
        let start = Date()
        let analyzer = SpeechAnalyzer(modules: [module])
        let file = try AVAudioFile(forReading: phrase.url)
        async let text: String = {
            var text = ""
            if let module = module as? DictationTranscriber {
                var last = ""
                for try await result in module
                    .results {
                    if result.isFinal { text += String(result.text.characters) }
                    else { last = String(result.text.characters) }
                    }
                if text.isEmpty { text = last.isEmpty ? "" : "(volatile) " + last }
            } else if let module = module as? SpeechTranscriber {
                for try await result in module.results where result.isFinal {
                    text += String(result.text.characters)
                }
            }
            return text
        }()
        if let last = try await analyzer.analyzeSequence(from: file) {
            try await analyzer.finalizeAndFinish(through: last)
        } else {
            await analyzer.cancelAndFinishNow()
        }
        let result = try await text
        return (result.trimmingCharacters(in: .whitespaces), Date().timeIntervalSince(start))
    } catch {
        return ("error: \(error)", 0)
    }
}

enum SpeechBench {
    static func runIfRequested() async {
        if ProcessInfo.processInfo.argumentValue("-voiceFile") != nil {
            try? await Task.sleep(for: .seconds(1))
            do {
                try await VoiceEntryController.shared.start()
            } catch {
                print("voice: \(error)")
            }
            return
        }
        guard ProcessInfo.processInfo.arguments.contains("-speechBench") else { return }
        var lines = ["SF authorization: \(SFSpeechRecognizer.authorizationStatus().rawValue)"]
        let transcriberLocales = await SpeechTranscriber.supportedLocales.map { $0.identifier(.bcp47) }.sorted()
        lines.append("SpeechTranscriber locales: \(transcriberLocales.joined(separator: " "))")
        let dictationRussian = await DictationTranscriber.supportedLocales
            .contains { $0.identifier(.bcp47).hasPrefix("ru") }
        lines.append("Dictation ru: \(dictationRussian)")
        for phrase in phrases() {
            lines.append("")
            lines.append("\(phrase.id)  «\(phrase.text)»")
            for (name, onDevice) in [("SF server   ", false), ("SF on-device", true)] {
                let (text, time) = await sf(phrase, onDevice: onDevice)
                lines.append("  \(name)  \(String(format: "%.2fs", time))  \(text)")
            }
            for (name, dictation) in [("Transcriber ", false), ("Dictation   ", true)] {
                let (text, time) = await analyzer(phrase, dictation: dictation)
                lines.append("  \(name)  \(String(format: "%.2fs", time))  \(text)")
            }
        }
        let url = URL.documentsDirectory.appendingPathComponent("speechbench/results.txt")
        try? lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
        print(lines.joined(separator: "\n"))
    }
}
#endif
