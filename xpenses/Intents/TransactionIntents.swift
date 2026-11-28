// TransactionIntents.swift

import AppIntents
import SwiftUI

// MARK: - AddExpenseIntent

/// Records an expense without opening the app: Siri, Shortcuts, the Action Button, Spotlight.
struct AddExpenseIntent: AppIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Add Expense"
    static let description = IntentDescription("Records an expense in xpenses without opening the app.")
    static let supportedModes = IntentModes.background

    static var parameterSummary: some ParameterSummary {
        Summary("Add \(\.$amount) expense for \(\.$category)") {
            \.$wallet
            \.$note
        }
    }

    @Parameter(title: "Amount", requestValueDialog: "How much did you spend?") var amount: Double

    @Parameter(title: "Category") var category: CategoryEntity?

    @Parameter(title: "Wallet") var wallet: WalletEntity?

    @Parameter(title: "Note") var note: String?

    init() {}

    init(category: CategoryEntity?) {
        self.category = category
    }

    @MainActor func perform() throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        try IntentRecorder.record(
            type: .expense,
            amount: amount,
            categoryID: category?.id,
            walletID: wallet?.id,
            note: note,
        )
    }
}

// MARK: - AddIncomeIntent

struct AddIncomeIntent: AppIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Add Income"
    static let description = IntentDescription("Records income in xpenses without opening the app.")
    static let supportedModes = IntentModes.background

    static var parameterSummary: some ParameterSummary {
        Summary("Add \(\.$amount) income for \(\.$category)") {
            \.$wallet
            \.$note
        }
    }

    @Parameter(title: "Amount", requestValueDialog: "How much did you get?") var amount: Double

    @Parameter(title: "Category") var category: CategoryEntity?

    @Parameter(title: "Wallet") var wallet: WalletEntity?

    @Parameter(title: "Note") var note: String?

    @MainActor func perform() throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        try IntentRecorder.record(
            type: .income,
            amount: amount,
            categoryID: category?.id,
            walletID: wallet?.id,
            note: note,
        )
    }
}

// MARK: - LogTransactionIntent

/// "Log spending" → Siri asks what it was → "coffee four fifty".
struct LogTransactionIntent: AppIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Log Spending"
    static let description =
        IntentDescription("Records a transaction from a phrase like “coffee 4.50” or “salary 3000”.")
    static let supportedModes = IntentModes.background

    static var parameterSummary: some ParameterSummary {
        Summary("Log \(\.$phrase)")
    }

    @Parameter(title: "Phrase", requestValueDialog: "What did you spend on, and how much?") var phrase: String

    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let library = Library.fetch()
        guard let result = await QuickEntryParser.parse(phrase, library: library) else {
            throw IntentRecorder.Failure.noAmount
        }
        let draft = result.draft
        return try IntentRecorder.record(
            type: draft.type,
            amount: draft.amount,
            categoryID: draft.categoryID,
            walletID: draft.walletID,
            note: draft.comment,
        )
    }
}

// MARK: - SpendingSummaryIntent

struct SpendingSummaryIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Spending"
    static let description = IntentDescription("Tells how much you spent today, this week or this month.")
    static let supportedModes = IntentModes.background

    static var parameterSummary: some ParameterSummary {
        Summary("Spending \(\.$period)")
    }

    @Parameter(title: "Period", default: .today) var period: SpendingPeriod

    @MainActor func perform() -> some IntentResult & ReturnsValue<Double> & ProvidesDialog & ShowsSnippetView {
        let library = Library.fetch()
        let spent = library.spent(library.transactions(in: period.interval))
        let text = library.money(spent)
        var dialog: IntentDialog =
            switch period {
            case .today: "You spent \(text) today."
            case .week: "You spent \(text) this week."
            case .month: "You spent \(text) this month."
            }
        if period == .month, let budget = Budget.shared.monthly {
            let left = budget - spent
            dialog = left >= 0
                ? "You spent \(text) this month, \(library.money(left)) left of your budget."
                : "You spent \(text) this month, \(library.money(-left)) over your budget."
        }
        return .result(value: spent, dialog: dialog, view: SummarySnippet(snapshot: AppSync.makeSnapshot(library)))
    }
}

// MARK: - IntentRecorder

@MainActor enum IntentRecorder {
    enum Failure: Error, CustomLocalizedStringResourceConvertible {
        case noAmount, noWallet

        var localizedStringResource: LocalizedStringResource {
            switch self {
            case .noAmount: "I couldn’t find an amount. Try “coffee 4.50”."
            case .noWallet: "Add a wallet in xpenses first."
            }
        }
    }

    static func record(
        type: TransactionType,
        amount: Double,
        categoryID: UUID?,
        walletID: UUID?,
        note: String?,
    ) throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        guard amount > 0 else { throw Failure.noAmount }
        let library = Library.fetch()
        guard let wallet = library.wallet(walletID) ?? library.defaultWallet else { throw Failure.noWallet }
        let category = library.category(categoryID)
        let draft = TransactionDraft(
            type: type,
            amount: amount,
            walletID: wallet.id,
            categoryID: category?.type.rawValue == type.rawValue ? category?.id : nil,
            comment: note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
        )
        guard let transaction = Ledger.add(draft) else { throw Failure.noWallet }
        let updated = Library.fetch()
        let amountText = updated.amountText(transaction)
        let title = transaction.comment.isEmpty ? updated.title(transaction) : transaction.comment
        let dialog: IntentDialog = "Added \(amountText): \(title)."
        return .result(dialog: dialog, view: TransactionSnippet(
            title: title,
            symbol: category.map { updated.symbol(of: $0).filledImage } ?? "questionmark",
            color: category?.color ?? .gray,
            amount: amountText,
            snapshot: AppSync.makeSnapshot(updated),
        ))
    }
}

// MARK: - TransactionSnippet

struct TransactionSnippet: View {
    let title: String
    let symbol: String
    let color: Color
    let amount: String
    let snapshot: SpendingSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                SymbolTile(symbol: symbol, color: color, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text("Saved to xpenses").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text(amount)
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
            }
            SummaryLine(snapshot: snapshot)
        }
        .padding()
    }
}

// MARK: - SummarySnippet

struct SummarySnippet: View {
    let snapshot: SpendingSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Today").font(.headline)
                Spacer()
                Text(snapshot.money(snapshot.spentToday))
                    .font(.title2.weight(.bold))
                    .monospacedDigit()
            }
            SummaryLine(snapshot: snapshot)
        }
        .padding()
    }
}

// MARK: - SummaryLine

private struct SummaryLine: View {
    let snapshot: SpendingSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("This month \(snapshot.money(snapshot.monthSpent))")
                Spacer()
                if let left = snapshot.budgetLeft {
                    Text(left >= 0 ? "\(snapshot.money(left)) left" : "\(snapshot.money(-left)) over")
                        .foregroundStyle(left >= 0 ? Color.secondary : Color.expense)
                }
            }
            .font(.subheadline.weight(.semibold))
            if let progress = snapshot.budgetProgress {
                ProgressBar(value: progress, color: progress >= 1 ? .expense : .brand, height: 6)
            }
        }
    }
}
