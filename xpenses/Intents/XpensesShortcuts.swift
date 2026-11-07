// XpensesShortcuts.swift

import AppIntents

/// Phrases Siri and Spotlight know without any setup.
struct XpensesShortcuts: AppShortcutsProvider {
    static let shortcutTileColor = ShortcutTileColor.purple

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogTransactionIntent(),
            phrases: [
                "Log spending in \(.applicationName)",
                "Log an expense in \(.applicationName)",
                "Track spending in \(.applicationName)",
                "Record a purchase in \(.applicationName)",
            ],
            shortTitle: "Log Spending",
            systemImageName: "text.bubble.fill",
        )
        AppShortcut(
            intent: VoiceEntryIntent(),
            phrases: [
                "Add expense by voice in \(.applicationName)",
                "Dictate an expense in \(.applicationName)",
            ],
            shortTitle: "Expense by Voice",
            systemImageName: "mic.fill",
        )
        AppShortcut(
            intent: AddExpenseIntent(),
            phrases: [
                "Add expense in \(.applicationName)",
                "Add an expense to \(.applicationName)",
                "New expense in \(.applicationName)",
                "Add \(\.$category) expense in \(.applicationName)",
                "Spent on \(\.$category) in \(.applicationName)",
            ],
            shortTitle: "Add Expense",
            systemImageName: "minus.circle.fill",
        )
        AppShortcut(
            intent: AddIncomeIntent(),
            phrases: [
                "Add income in \(.applicationName)",
                "Add \(\.$category) income in \(.applicationName)",
            ],
            shortTitle: "Add Income",
            systemImageName: "plus.circle.fill",
        )
        AppShortcut(
            intent: SpendingSummaryIntent(),
            phrases: [
                "How much did I spend in \(.applicationName)",
                "Show my spending in \(.applicationName)",
                "My \(.applicationName) spending \(\.$period)",
            ],
            shortTitle: "Spending",
            systemImageName: "chart.pie.fill",
        )
        AppShortcut(
            intent: OpenNewTransactionIntent(),
            phrases: [
                "Open new expense in \(.applicationName)",
            ],
            shortTitle: "New Expense",
            systemImageName: "square.and.pencil",
        )
    }
}
