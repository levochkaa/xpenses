// QuickEntryField.swift

import SwiftUI

/// "coffee 4.5" → opens the editor filled in.
struct QuickEntryField: View {
    @Environment(\.library) private var library
    @FocusState private var focused
    @State private var text = ""
    @State private var parsing = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "square.and.pencil")
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.brand)
            TextField("Type “coffee 4.5” or “taxi 12”", text: $text)
                .focused($focused)
                .submitLabel(.done)
                .onSubmit(submit)
            if parsing {
                ProgressView()
            } else if !text.isEmpty {
                Button(action: submit) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Color.brand)
                }
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18, style: .continuous))
        .animation(.snappy, value: text.isEmpty)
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
