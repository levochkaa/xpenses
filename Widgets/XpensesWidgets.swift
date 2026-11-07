// XpensesWidgets.swift

import AppIntents
import SwiftUI
import WidgetKit

// MARK: - XpensesWidgets

@main struct XpensesWidgets: WidgetBundle {
    var body: some Widget {
        SpendingWidget()
        LockScreenWidget()
        AddExpenseControl()
        TodayLiveActivity()
        VoiceEntryLiveActivity()
        VoiceEntryControl()
    }
}

// MARK: - SnapshotProvider

struct SnapshotProvider: TimelineProvider {
    func placeholder(in _: Context) -> SnapshotEntry {
        SnapshotEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        let snapshot = context.isPreview ? .placeholder : (SpendingSnapshot.load() ?? .placeholder)
        completion(SnapshotEntry(date: .now, snapshot: snapshot))
    }

    func getTimeline(in _: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let snapshot = SpendingSnapshot.load() ?? .placeholder
        let midnight = Calendar.current.startOfDay(for: .now.addingTimeInterval(86400))
        // A second entry at midnight shows today as zero until the app writes new totals.
        completion(Timeline(
            entries: [SnapshotEntry(date: .now, snapshot: snapshot), SnapshotEntry(date: midnight, snapshot: snapshot)],
            policy: .after(midnight.addingTimeInterval(60)),
        ))
    }
}

// MARK: - SpendingWidget

struct SpendingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "spending", provider: SnapshotProvider()) { entry in
            SpendingWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetBackground() }
                .widgetURL(DeepLink.overview.url)
        }
        .configurationDisplayName("Spending")
        .description("Today's and this month's spending, your budget and a quick + button.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - LockScreenWidget

struct LockScreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "lockScreen", provider: SnapshotProvider()) { entry in
            LockScreenView(entry: entry)
                .containerBackground(for: .widget) { Color.clear }
                .widgetURL(DeepLink.add(.expense).url)
        }
        .configurationDisplayName("Today")
        .description("Today's spending on the Lock Screen. Tap to add an expense.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - AddExpenseControl

struct AddExpenseControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.levochkaa.xpenses.addExpense") {
            ControlWidgetButton(action: OpenNewTransactionIntent(kind: .expense)) {
                Label("Add Expense", systemImage: "plus.circle.fill")
            }
        }
        .displayName("Add Expense")
        .description("Opens xpenses on a new expense.")
    }
}

#Preview(as: .systemSmall) {
    SpendingWidget()
} timeline: {
    SnapshotEntry(date: .now, snapshot: .placeholder)
}

#Preview(as: .systemMedium) {
    SpendingWidget()
} timeline: {
    SnapshotEntry(date: .now, snapshot: .placeholder)
}

// MARK: - VoiceEntryControl

struct VoiceEntryControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.levochkaa.xpenses.voiceEntry") {
            ControlWidgetButton(action: VoiceEntryIntent()) {
                Label("Expense by Voice", systemImage: "mic.fill")
            }
        }
        .displayName("Expense by Voice")
        .description("Say what you spent, like “coffee 4.50”.")
    }
}
