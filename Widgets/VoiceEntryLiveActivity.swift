// VoiceEntryLiveActivity.swift

import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

// MARK: - VoiceEntryLiveActivity

struct VoiceEntryLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: VoiceEntryAttributes.self) { context in
            VoiceLockScreen(state: context.state)
                .padding(16)
                .activityBackgroundTint(Color(hex: 0x1A1440).opacity(0.85))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VoicePhaseIcon(state: state)
                        .font(.title2)
                        .padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if state.phase == .saved, let amount = state.amount {
                        Text(amount)
                            .font(.title3.weight(.bold))
                            .monospacedDigit()
                            .padding(.trailing, 6)
                    } else if state.phase == .listening {
                        Text(timerInterval: state.startedAt...state.startedAt.addingTimeInterval(60), countsDown: false)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: 52)
                            .padding(.trailing, 6)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(VoiceTitle(state: state).text)
                        .font(.headline)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VoiceControls(state: state)
                        .padding(.horizontal, 6)
                }
            } compactLeading: {
                VoicePhaseIcon(state: state)
            } compactTrailing: {
                switch state.phase {
                case .listening:
                    VoiceLevels(levels: Array(state.levels.suffix(5)), height: 16)
                        .frame(width: 34)
                case .saving:
                    ProgressView().tint(.white)
                case .saved:
                    Text(state.amount ?? "")
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(maxWidth: 70)
                case .failed:
                    Image(systemName: "exclamationmark")
                }
            } minimal: {
                VoicePhaseIcon(state: state)
            }
            .keylineTint(.brand)
        }
    }
}

// MARK: - VoiceTitle

private struct VoiceTitle {
    let state: VoiceEntryAttributes.ContentState

    var text: LocalizedStringResource {
        switch state.phase {
        case .listening: "Listening…"
        case .saving: "Saving…"
        case .saved: "Saved"
        case .failed: "Not saved"
        }
    }
}

// MARK: - VoicePhaseIcon

private struct VoicePhaseIcon: View {
    let state: VoiceEntryAttributes.ContentState

    var body: some View {
        switch state.phase {
        case .listening:
            Image(systemName: "mic.fill").foregroundStyle(Color.expense)
        case .saving:
            Image(systemName: "waveform").foregroundStyle(Color.highlight)
        case .saved:
            Image(systemName: state.symbol ?? "checkmark")
                .foregroundStyle(.white)
                .padding(4)
                .background(Color(hex: state.colorHex ?? 0x5B4BFF), in: .rect(cornerRadius: 6))
        case .failed:
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
        }
    }
}

// MARK: - VoiceLockScreen

private struct VoiceLockScreen: View {
    let state: VoiceEntryAttributes.ContentState

    private var subtitle: String? {
        switch state.phase {
        case .listening: state.transcript
            .flatMap { $0.isEmpty ? nil : $0 } ?? String(localized: "Say something like “coffee 4.50”")
        case .saving: state.transcript
        case .saved: state.title
        case .failed: state.message
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                VoicePhaseIcon(state: state)
                    .font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(VoiceTitle(state: state).text)
                        .font(.headline)
                        .foregroundStyle(.white)
                    if let subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 0)
                if state.phase == .saved, let amount = state.amount {
                    Text(amount)
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }
            }
            VoiceControls(state: state)
        }
    }
}

// MARK: - VoiceControls

/// Cancel and Stop while listening, Undo after saving.
private struct VoiceControls: View {
    let state: VoiceEntryAttributes.ContentState

    var body: some View {
        HStack(spacing: 10) {
            switch state.phase {
            case .listening:
                Button(intent: CancelVoiceEntryIntent()) {
                    Label("Cancel", systemImage: "xmark")
                }
                .tint(.gray)
                VoiceLevels(levels: state.levels, height: 30)
                    .frame(maxWidth: .infinity)
                Button(intent: StopVoiceEntryIntent()) {
                    Label("Done", systemImage: "checkmark")
                }
                .tint(.brand)
            case .saving:
                VoiceLevels(levels: state.levels, height: 30, color: .gray)
                    .frame(maxWidth: .infinity)
            case .saved:
                if let id = state.transactionID {
                    Spacer()
                    Button(intent: UndoVoiceEntryIntent(transactionID: id)) {
                        Label("Undo", systemImage: "arrow.uturn.backward")
                            .labelStyle(.titleAndIcon)
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)
                }
            case .failed:
                Spacer()
                Link(destination: DeepLink.add(.expense).url) {
                    Label("Add in xpenses", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                }
                .tint(.white)
            }
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.circle)
        .controlSize(.large)
    }
}

// MARK: - VoiceLevels

private struct VoiceLevels: View {
    let levels: [Double]
    var height: CGFloat
    var color = Color.expense

    var body: some View {
        let count = VoiceEntryAttributes.ContentState.levelCount
        let padded = Array(repeating: 0.0, count: max(count - levels.count, 0)) + levels.suffix(count)
        HStack(spacing: 3) {
            ForEach(padded.indices, id: \.self) { index in
                Capsule()
                    .fill(color)
                    .frame(width: 3, height: 3 + (height - 3) * padded[index])
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

#Preview("Lock Screen", as: .content, using: VoiceEntryAttributes()) {
    VoiceEntryLiveActivity()
} contentStates: {
    VoiceEntryAttributes.ContentState(
        phase: .listening,
        startedAt: .now,
        transcript: "coffee four fifty",
        levels: [0.1, 0.5, 0.8, 0.4, 0.7, 0.2],
    )
    VoiceEntryAttributes.ContentState(
        phase: .saved,
        startedAt: .now,
        title: "Coffee",
        amount: "-$4.50",
        symbol: "fork.knife",
        colorHex: 0xFF4F9A,
        transactionID: "x",
    )
    VoiceEntryAttributes.ContentState(phase: .failed, startedAt: .now, message: "No amount in “coffee”.")
}
