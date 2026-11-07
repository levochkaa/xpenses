// OpenIntents.swift

import AppIntents

// MARK: - OpenNewTransactionIntent

/// Opens the app on a new transaction. Used by the Control Center control, the Action Button and widgets.
/// The widget extension compiles it for its buttons; the app performs it.
struct OpenNewTransactionIntent: AppIntent {
    static let title: LocalizedStringResource = "New Expense"
    static let description = IntentDescription("Opens xpenses on a new expense.")
    static let supportedModes = IntentModes.foreground(.immediate)

    @Parameter(title: "Type", default: .expense) var kind: TransactionKindEntity

    init() {}

    init(kind: TransactionKindEntity) {
        self.kind = kind
    }

    @MainActor func perform() -> some IntentResult {
        #if !WIDGET_EXTENSION
        Router.shared.open(.add(DeepLink.TransactionKind(rawValue: kind.rawValue) ?? .expense))
        #endif
        return .result()
    }
}

// MARK: - TransactionKindEntity

enum TransactionKindEntity: String, AppEnum {
    case expense, income, transfer

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Transaction type"
    static let caseDisplayRepresentations: [TransactionKindEntity: DisplayRepresentation] = [
        .expense: "Expense",
        .income: "Income",
        .transfer: "Transfer",
    ]
}
