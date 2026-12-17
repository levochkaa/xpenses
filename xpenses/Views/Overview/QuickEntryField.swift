// QuickEntryField.swift

import SwiftUI

/// "coffee 4.5" → opens the editor filled in. The mic dictates the phrase, as voice entry does.
struct QuickEntryField: View {
    @Environment(\.library) private var library
    @FocusState private var focused
    @State private var text = ""
    @State private var parsing = false
    @State private var voice = VoiceEntryController.shared
    @State private var voiceFailed = false

    private var listening: Bool { voice.dictating && voice.state == .listening }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "square.and.pencil")
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.brand)
            TextField(
                listening ? "Listening…" : "Quick add",
                text: listening ? .constant(voice.transcript) : $text,
                prompt: Text(""),
            )
            .overlay(alignment: .leading) {
                if listening ? voice.transcript.isEmpty : text.isEmpty {
                    ViewThatFits(in: .horizontal) {
                        if listening {
                            Text("Listening…")
                        } else {
                            Text("Type “coffee 4.5” or “taxi 12”")
                            Text("Quick add")
                        }
                    }
                    .lineLimit(1)
                    .foregroundStyle(Color(uiColor: .placeholderText))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .focused($focused)
            .submitLabel(.done)
            .onSubmit(submit)
            .disabled(listening)
            if parsing || (voice.dictating && voice.state == .saving) {
                ProgressView()
            } else if !text.isEmpty, !listening {
                Button(action: submit) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Color.brand)
                }
                .accessibilityLabel(Text("Add"))
                .transition(.scale.combined(with: .opacity))
            } else {
                Button(action: toggleDictation) {
                    Image(systemName: listening ? "stop.circle.fill" : "mic.fill")
                        .font(listening ? .title2 : .body.weight(.semibold))
                        .foregroundStyle(listening ? Color.expense : Color.brand)
                        .frame(width: 32, height: 32)
                        .contentShape(.rect)
                        .symbolEffect(.pulse, isActive: listening)
                }
                .accessibilityLabel(Text(listening ? "Stop Listening" : "Dictate"))
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18, style: .continuous))
        .animation(.snappy, value: text.isEmpty)
        .animation(.snappy, value: listening)
        .onChange(of: voice.dictated) { _, dictation in
            guard let dictation, !dictation.text.isEmpty else { return }
            text = dictation.text
            submit()
        }
        .alert("Couldn't listen", isPresented: $voiceFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Allow the microphone for xpenses in Settings.")
        }
    }

    private func toggleDictation() {
        focused = false
        Task {
            if listening {
                await voice.stop()
            } else {
                do {
                    try await voice.dictate()
                } catch {
                    voiceFailed = true
                }
            }
        }
    }

    private func submit() {
        let phrase = text
        guard !phrase.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        parsing = true
        Task {
            let result = await QuickEntryParser.parse(phrase, library: library)
            parsing = false
            if let result {
                text = ""
                focused = false
                Router.shared.add(draft: result.draft)
            } else {
                var draft = TransactionDraft()
                draft.comment = phrase
                Router.shared.add(draft: draft)
                text = ""
            }
        }
    }
}
