// TransactionEditor.swift

import SwiftUI

// MARK: - TransactionEditor

struct TransactionEditor: View {
    enum AmountTarget { case amount, transfer }

    @AppStorage("keypadLayout", store: .shared) private var keypadLayout = KeypadLayout.phone
    @Environment(\.library) private var library
    @Environment(\.dismiss) private var dismiss
    @FocusState private var noteFocused: Bool
    /// The amount and the keypad go beside the form when the sheet is wider than tall: iPhone landscape and the
    /// unfolded iPhone Duo.
    @State private var wide = false
    /// Room for taller keys beside the form on the unfolded iPhone Duo, not in iPhone landscape.
    @State private var tall = false

    @State private var type: TransactionType
    @State private var expression: String
    @State private var transferExpression: String
    @State private var walletID: Wallet.ID?
    @State private var transferWalletID: Wallet.ID?
    @State private var categoryID: Category.ID?
    @State private var date: Date
    @State private var comment: String
    @State private var target = AmountTarget.amount
    @State private var transferEdited = false
    @State private var addCategory = false
    @State private var confirmDelete = false
    @State private var saved = 0

    let request: EditorRequest

    private var amount: Double { Calculator.evaluate(expression) }
    private var wallet: Wallet? { library.wallet(walletID) }
    private var transferWallet: Wallet? { library.wallet(transferWalletID) }
    /// A transfer takes two amounts: what left one wallet and what reached the other. They differ by a fee or a
    /// bank's rate even when both wallets hold the same currency.
    private var showsSecondAmount: Bool { type == .transfer && transferWallet != nil }
    private var sameCurrency: Bool {
        library.code(of: wallet).lowercased() == library.code(of: transferWallet).lowercased()
    }

    /// Follows the first amount until it is typed by hand.
    private var transferAmount: Double {
        guard showsSecondAmount else { return amount }
        if transferEdited { return Calculator.evaluate(transferExpression) }
        return suggestedTransfer ?? 0
    }

    /// The amount itself in the same currency, else converted to the receiving wallet's currency with the cached
    /// rates.
    private var suggestedTransfer: Double? {
        if sameCurrency { return amount }
        guard let general = library.toGeneral(amount, wallet: wallet) else { return nil }
        let code = library.code(of: transferWallet).lowercased()
        if code == library.general.code.lowercased() { return general }
        guard let rate = library.rates[code] else { return nil }
        return (general * rate * 100).rounded() / 100
    }

    private var draft: TransactionDraft {
        TransactionDraft(
            type: type,
            amount: amount,
            transferAmount: type == .transfer ? transferAmount : nil,
            walletID: walletID,
            transferWalletID: type == .transfer ? transferWalletID : nil,
            categoryID: type == .transfer ? nil : categoryID,
            timestamp: date,
            comment: comment.trimmingCharacters(in: .whitespacesAndNewlines),
        )
    }

    // MARK: Categories

    /// Top-level categories of the current type, most used in the last 90 days first. A subcategory's use counts
    /// for its parent.
    private var sortedCategories: [Category] {
        let uses = library.recentCategoryUses
        return library.topCategories
            .filter { $0.type.rawValue == type.rawValue }
            .enumerated()
            .sorted { lhs, rhs in
                let left = uses[lhs.element.id] ?? 0
                let right = uses[rhs.element.id] ?? 0
                return left == right ? lhs.offset < rhs.offset : left > right
            }
            .map(\.element)
    }

    init(request: EditorRequest) {
        self.request = request
        let draft = request.draft
        _type = State(initialValue: draft.type)
        _expression = State(initialValue: draft.amount > 0 ? Self.plain(draft.amount) : "")
        _transferExpression = State(initialValue: (draft.transferAmount ?? 0) > 0
            ? Self.plain(draft.transferAmount ?? 0)
            : "")
        _walletID = State(initialValue: draft.walletID)
        _transferWalletID = State(initialValue: draft.transferWalletID)
        _categoryID = State(initialValue: draft.categoryID)
        _date = State(initialValue: draft.timestamp)
        _comment = State(initialValue: draft.comment)
        _transferEdited = State(initialValue: request.transaction != nil)
    }

    var body: some View {
        NavigationStack {
            let compact = wide
            (compact ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))) {
                ScrollView {
                    VStack(spacing: 20) {
                        if !compact { amountHeader }
                        walletRows
                        if type != .transfer { categoryGrid }
                        details
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                }
                .scrollDismissesKeyboard(.interactively)

                if compact {
                    // Like Calculator: the amount being typed sits right above the keys.
                    VStack(spacing: 0) {
                        amountHeader
                            .frame(maxHeight: .infinity)
                        if !noteFocused {
                            keypad(keyHeight: tall ? 64 : 44)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .frame(maxWidth: 360)
                    .background(.bar)
                } else if !noteFocused {
                    keypad(keyHeight: 52)
                        .background(.bar)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.snappy, value: noteFocused)
            .background {
                // Measured without the keyboard: on the folded iPhone Duo the note's keyboard leaves the sheet
                // wider than tall, which moved the amount beside the form.
                Color.clear
                    .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
                        wide = size.width > size.height * 1.15
                        tall = size.height > 480
                    }
                    .ignoresSafeArea(.keyboard)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .principal) {
                    Picker("Type", selection: $type.animation(.snappy)) {
                        ForEach(TransactionType.allCases) { type in
                            Text(type.name).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 250)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", action: save)
                        .buttonStyle(.glassProminent)
                        .disabled(!draft.isValid)
                }
            }
            .onChange(of: type) { _, newType in
                if let category = library.category(categoryID), category.type.rawValue != newType.rawValue {
                    categoryID = nil
                }
                if newType == .transfer, transferWalletID == nil {
                    transferWalletID = library.activeWallets.first(where: { $0.id != walletID })?.id
                }
                target = .amount
            }
            .onChange(of: [library.code(of: wallet), library.code(of: transferWallet)]) {
                // A received amount typed for one currency means nothing in another.
                transferEdited = false
                transferExpression = ""
            }
            .onAppear {
                // A transfer saved with one amount on both sides keeps following the first until the second is
                // typed.
                if let transaction = request.transaction, transaction.type == .transfer, sameCurrency,
                   (transaction.transferAmount ?? transaction.amount) == transaction.amount
                {
                    transferEdited = false
                }
            }
            .sheet(isPresented: $addCategory) {
                CategoryEditor(category: nil, type: CategoryType(rawValue: type.rawValue) ?? .expense)
            }
            .confirmationDialog("Delete this transaction?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    if let transaction = request.transaction { Ledger.delete([transaction]) }
                    dismiss()
                }
            }
            .sensoryFeedback(.success, trigger: saved)
        }
        .presentationDragIndicator(.visible)
    }

    // MARK: Amount

    private var amountHeader: some View {
        VStack(spacing: 6) {
            amountText(
                expression: expression,
                value: amount,
                wallet: wallet,
                active: target == .amount,
            )
            .onTapGesture { target = .amount
                noteFocused = false
            }

            if showsSecondAmount {
                Image(systemName: "arrow.down")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                amountText(
                    expression: transferEdited ? transferExpression : Self.plain(suggestedTransfer ?? 0),
                    value: transferAmount,
                    wallet: transferWallet,
                    active: target == .transfer,
                    size: 34,
                )
                .onTapGesture {
                    if !transferEdited {
                        transferExpression = Self.plain(suggestedTransfer ?? 0)
                        transferEdited = true
                    }
                    target = .transfer
                    noteFocused = false
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
    }

    // MARK: Wallets

    private var walletRows: some View {
        VStack(spacing: 0) {
            walletPicker(title: type == .transfer ? "From" : "Wallet", selection: $walletID)
            if type == .transfer {
                Divider().padding(.leading, 58)
                walletPicker(title: "To", selection: $transferWalletID)
            }
        }
        .card(padding: 6)
    }

    /// Up to eight categories fit as a grid; more scroll sideways in two rows, so the date and
    /// note stay in reach above the keypad. The chosen category's subcategories follow under it.
    @ViewBuilder private var categoryGrid: some View {
        let categories = sortedCategories
        VStack(alignment: .leading, spacing: 12) {
            if categories.count > 7 {
                ScrollView(.horizontal) {
                    LazyHGrid(
                        rows: [GridItem(.fixed(84), spacing: 6), GridItem(.fixed(84), spacing: 6)],
                        spacing: 8,
                    ) {
                        categoryCells(categories)
                    }
                    .padding(.horizontal, 2)
                }
                .scrollIndicators(.hidden)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 14) {
                    categoryCells(categories)
                }
            }
            subcategoryChips
        }
        .card(padding: 14)
        .sensoryFeedback(.selection, trigger: categoryID)
    }

    /// The chosen category's subcategories. A transaction saved with one counts toward the category too.
    @ViewBuilder private var subcategoryChips: some View {
        let parentID = library.topID(categoryID)
        let subcategories = library.subcategories(of: parentID)
        if let parentID, !subcategories.isEmpty, let parent = library.category(parentID) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(subcategories) { subcategory in
                        let selected = subcategory.id == categoryID
                        Button {
                            withAnimation(.snappy) { categoryID = selected ? parentID : subcategory.id }
                        } label: {
                            Text(subcategory.name.localized)
                                .font(.subheadline.weight(selected ? .semibold : .medium))
                                .foregroundStyle(selected ? Color.white : .primary)
                                .padding(.horizontal, 14)
                                .frame(height: 34)
                                .background(
                                    selected ? AnyShapeStyle(parent.color) : AnyShapeStyle(Color(.tertiarySystemFill)),
                                    in: .capsule,
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
            .scrollIndicators(.hidden)
            .transition(.opacity)
        }
    }

    // MARK: Details

    private var details: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                SymbolTile(symbol: "calendar", color: .brandOrange, size: 32)
                DatePicker(
                    "Date",
                    selection: $date,
                    in: ...Date.now.addingTimeInterval(86400 * 365),
                    displayedComponents: [.date],
                )
                .font(.body.weight(.medium))
            }
            .padding(10)
            Divider().padding(.leading, 54)
            HStack(spacing: 12) {
                SymbolTile(symbol: "text.alignleft", color: .brandPurple, size: 32)
                TextField("Note", text: $comment, axis: .vertical)
                    .focused($noteFocused)
                    .submitLabel(.done)
                    .onSubmit { noteFocused = false }
            }
            .padding(10)
            if request.transaction != nil {
                Divider().padding(.leading, 54)
                Button(role: .destructive) { confirmDelete = true } label: {
                    HStack(spacing: 12) {
                        SymbolTile(symbol: "trash.fill", color: .expense, size: 32)
                        Text("Delete transaction")
                        Spacer()
                    }
                    .padding(10)
                }
                .foregroundStyle(Color.expense)
            }
        }
        .card(padding: 6)
    }

    private func keypad(keyHeight: CGFloat) -> some View {
        Keypad(layout: keypadLayout, onKey: input, onDelete: deleteLast, onClear: clear, keyHeight: keyHeight)
    }

    @ViewBuilder private func categoryCells(_ categories: [Category]) -> some View {
        let chosen = library.topID(categoryID)
        let scrolling = categories.count > 7
        let lines = wide && !scrolling ? 2 : 1
        ForEach(categories) { category in
            let selected = category.id == chosen
            Button {
                withAnimation(.snappy) { categoryID = selected ? nil : category.id }
            } label: {
                VStack(spacing: 6) {
                    CategoryTile(category: category, size: 50)
                        .padding(5)
                        .overlay {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(category.color, lineWidth: selected ? 3 : 0)
                        }
                        .opacity(chosen == nil || selected ? 1 : 0.45)
                    Text(category.name.localized)
                        .font(.caption.weight(selected ? .bold : .medium))
                        .foregroundStyle(selected ? .primary : .secondary)
                        .lineLimit(lines, reservesSpace: lines > 1)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.center)
                }
                .frame(width: scrolling ? 76 : nil)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
        Button { addCategory = true } label: {
            VStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [5]))
                    .foregroundStyle(.secondary)
                    .frame(width: 50, height: 50)
                    .overlay {
                        Image(systemName: "plus").font(.title3.weight(.semibold)).foregroundStyle(.secondary)
                    }
                    .padding(5)
                Text("New")
                    .font(.caption.weight(.medium))
                    .lineLimit(lines, reservesSpace: lines > 1)
                    .foregroundStyle(.secondary)
            }
            .frame(width: scrolling ? 76 : nil)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Add category"))
    }

    private func amountText(
        expression: String,
        value: Double,
        wallet: Wallet?,
        active: Bool,
        size: CGFloat = 54,
    ) -> some View {
        let currency = library.currency(of: wallet)
        let sign = type == .expense ? "−" : type == .income ? "+" : ""
        let shown = expression.isEmpty ? "0" : expression
        return VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(sign + shown)
                    .font(.system(size: size, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                Text(currency?.symbol ?? currency?.currencyCode ?? library.general.code)
                    .font(.system(size: size * 0.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(type == .income ? Color.income : .primary)
            .opacity(expression.isEmpty ? 0.35 : 1)
            if Calculator.hasOperation(expression) {
                Text("= \(library.money(value, wallet: wallet))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            if let code = currency?.currencyCode, code.lowercased() != library.general.code.lowercased(), value > 0 {
                HStack(spacing: 6) {
                    CurrencyTag(code: code)
                    if let converted = library.toGeneral(value, code: code) {
                        Text("≈ \(library.money(converted))")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background {
            if showsSecondAmount, active {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.brand.opacity(0.1))
            }
        }
        .animation(.snappy, value: expression)
    }

    private func walletPicker(title: LocalizedStringResource, selection: Binding<Wallet.ID?>) -> some View {
        Menu {
            Picker(selection: selection) {
                // An archived wallet is offered only when the transaction is already in it.
                ForEach(library.wallets
                    .filter { !library.archived.contains($0.id) || $0.id == selection.wrappedValue })
                {
                    wallet in
                    Label {
                        Text(wallet.name.localized)
                        Text(library.money(wallet.balance, wallet: wallet))
                    } icon: {
                        Image(menuIconOf: wallet, library: library)
                    }
                    .tag(Optional(wallet.id))
                }
            } label: {
                EmptyView()
            }
        } label: {
            let wallet = library.wallet(selection.wrappedValue)
            HStack(spacing: 12) {
                WalletTile(wallet: wallet, size: 38)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(wallet?.name.localized ?? String(localized: "Select"))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                }
                Spacer()
                if let wallet {
                    Text(library.money(wallet.balance, wallet: wallet))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(10)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// The number as the keypad types it. A balance takes 8 digits, a satoshi's worth of a crypto wallet.
    static func plain(_ value: Double, digits: Int = 6) -> String {
        value
            .formatted(.number.precision(.fractionLength(0...digits))
                .grouping(.never)
                .locale(Locale(identifier: "en_US_POSIX")))
    }

    // MARK: Input

    private func input(_ key: String) {
        noteFocused = false
        if target == .transfer {
            transferExpression = Calculator.append(key, to: transferExpression)
        } else {
            expression = Calculator.append(key, to: expression)
        }
    }

    private func deleteLast() {
        if target == .transfer {
            if !transferExpression.isEmpty { transferExpression.removeLast() }
        } else if !expression.isEmpty {
            expression.removeLast()
        }
    }

    private func clear() {
        if target == .transfer { transferExpression = "" } else { expression = "" }
    }

    private func save() {
        guard draft.isValid else { return }
        if let transaction = request.transaction {
            Ledger.update(transaction, with: draft)
        } else {
            Ledger.add(draft)
        }
        saved += 1
        dismiss()
    }
}

// MARK: - Calculator

enum Calculator {
    static func hasOperation(_ expression: String) -> Bool {
        expression.dropFirst().contains(where: { $0 == "+" || $0 == "−" || $0 == "×" || $0 == "÷" })
    }

    /// Adds a key to an expression. Amounts stop at cents, `decimals` lets a balance go further.
    static func append(_ key: String, to expression: String, decimals: Int = 2) -> String {
        let operators: Set = ["+", "−", "×", "÷"]
        var expression = expression
        if key == "=" { return Editor.plain(evaluate(expression)) }
        if operators.contains(key) {
            guard !expression.isEmpty else { return expression }
            if let last = expression.last, operators.contains(String(last)) { expression.removeLast() }
            return expression + key
        }
        let currentNumber = expression.split(whereSeparator: { operators.contains(String($0)) })
            .last
            .map(String.init) ?? ""
        let endsWithOperator = expression.last.map { operators.contains(String($0)) } ?? true
        let number = endsWithOperator ? "" : currentNumber
        if key == "." {
            if number.contains(".") { return expression }
            return expression + (number.isEmpty ? "0." : ".")
        }
        if let dot = number.firstIndex(of: "."),
           number.distance(from: dot, to: number.endIndex) > decimals { return expression }
        if number == "0" { expression.removeLast() }
        if number.count >= 12 { return expression }
        return expression + key
    }

    /// Evaluates "12+3.5×2" left to right with × and ÷ first, as an amount: cents, never below zero.
    static func evaluate(_ expression: String) -> Double {
        max((value(expression) * 100).rounded() / 100, 0)
    }

    /// The exact result, which a balance needs: it keeps a crypto wallet's decimals.
    static func value(_ expression: String) -> Double {
        var numbers = [Double]()
        var ops = [Character]()
        var current = ""
        for character in expression {
            if "+−×÷".contains(character), !current.isEmpty {
                numbers.append(Double(current) ?? 0)
                ops.append(character)
                current = ""
            } else {
                current.append(character)
            }
        }
        if let value = Double(current) { numbers.append(value) } else if !ops.isEmpty { ops.removeLast() }
        guard !numbers.isEmpty else { return 0 }
        var terms = [numbers[0]]
        var termOps = [Character]()
        for (index, op) in ops.enumerated() where index + 1 < numbers.count {
            let value = numbers[index + 1]
            switch op {
            case "×": terms[terms.count - 1] *= value
            case "÷": terms[terms.count - 1] = value == 0 ? 0 : terms[terms.count - 1] / value
            default:
                terms.append(value)
                termOps.append(op)
            }
        }
        var result = terms[0]
        for (index, op) in termOps.enumerated() {
            result += op == "+" ? terms[index + 1] : -terms[index + 1]
        }
        return result
    }
}

private typealias Editor = TransactionEditor

// MARK: - KeypadLayout

/// Which digits the keypad's top row holds: 1 2 3 like the phone dialer and most money apps (the default), or 7 8 9
/// like Calculator and computer keyboards.
enum KeypadLayout: String, CaseIterable, Identifiable {
    case phone, calculator

    var id: String { rawValue }

    var title: String {
        switch self {
        case .phone: "1 2 3"
        case .calculator: "7 8 9"
        }
    }

    fileprivate var rows: [[String]] {
        let digits = [["7", "8", "9"], ["4", "5", "6"], ["1", "2", "3"]]
        let ordered = self == .calculator ? digits : digits.reversed()
        return zip(ordered, ["÷", "×", "−"]).map { $0 + [$1] } + [[".", "0", "⌫", "+"]]
    }
}

// MARK: - Keypad

struct Keypad: View {
    let layout: KeypadLayout
    let onKey: (String) -> Void
    let onDelete: () -> Void
    let onClear: () -> Void
    var keyHeight: CGFloat = 52

    private var rows: [[String]] { layout.rows }

    var body: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(rows, id: \.self) { row in
                GridRow {
                    ForEach(row, id: \.self) { key in
                        keyButton(key)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 6)
    }

    @ViewBuilder private func keyButton(_ key: String) -> some View {
        let isOperator = ["+", "−", "×", "÷"].contains(key)
        Button {
            switch key {
            case "⌫": onDelete()
            default: onKey(key)
            }
        } label: {
            Group {
                if key == "⌫" {
                    Image(systemName: "delete.left")
                } else {
                    Text(key)
                }
            }
            .font(.system(size: isOperator ? 26 : 28, weight: isOperator ? .semibold : .medium, design: .rounded))
            .foregroundStyle(isOperator ? Color.brand : .primary)
            .frame(maxWidth: .infinity)
            .frame(height: keyHeight)
            .contentShape(.rect)
        }
        .buttonStyle(KeyStyle())
        .simultaneousGesture(LongPressGesture(minimumDuration: 0.5).onEnded { _ in
            if key == "⌫" { onClear() }
        })
    }
}

// MARK: - KeyStyle

/// Opaque keys, like the system keyboard's: the keypad is content, not the glass controls layer.
struct KeyStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                configuration.isPressed ? Color(.systemGray4) : Color(.secondarySystemGroupedBackground),
                in: .rect(cornerRadius: 18, style: .continuous),
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
    }
}
