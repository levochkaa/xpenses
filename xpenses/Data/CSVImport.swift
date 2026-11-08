// CSVImport.swift

import SwiftData
import SwiftUI

// MARK: - CSVImport

/// Transactions read from a CSV file: xpenses' own export or a ZenMoney dump. Wallets, categories and currencies
/// come from the file too. Free: switching from another app should not cost anything.
struct CSVImport {
    struct Row: Equatable {
        var date: Date
        var type: TransactionType
        var amount: Double
        var wallet: String
        var currency: String
        var category: String?
        var toWallet: String?
        var toAmount: Double?
        var toCurrency: String?
        var note = ""
    }

    struct Summary: Equatable {
        let transactions: Int
        let wallets: Int
        let categories: Int
    }

    enum Failure: Error {
        case unknownFormat
        case empty
    }

    private static let day = formatter("yyyy-MM-dd")
    private static let dayAndTime = formatter("yyyy-MM-dd HH:mm:ss")
    private static let iso = ISO8601DateFormatter()

    let rows: [Row]

    /// Wallet names with their currency codes, the most used first.
    var wallets: [(name: String, currency: String)] {
        var currencies = [String: String]()
        var uses = [String: Int]()
        for row in rows {
            if currencies[row.wallet] == nil { currencies[row.wallet] = row.currency }
            uses[row.wallet, default: 0] += 1
            if let to = row.toWallet {
                if currencies[to] == nil { currencies[to] = row.toCurrency ?? row.currency }
                uses[to, default: 0] += 1
            }
        }
        return uses.keys
            .sorted { uses[$0, default: 0] != uses[$1, default: 0]
                ? uses[$0, default: 0] > uses[$1, default: 0]
                : $0 < $1
            }
            .map { ($0, currencies[$0] ?? "usd") }
    }

    /// Category names with their type, the most used first.
    var categories: [(name: String, type: CategoryType)] {
        var uses = [String: (CategoryType, Int)]()
        for row in rows {
            guard let name = row.category, row.type != .transfer else { continue }
            let type: CategoryType = row.type == .income ? .income : .expense
            let key = "\(type.rawValue)\u{1}\(name)"
            uses[key] = (type, (uses[key]?.1 ?? 0) + 1)
        }
        return uses
            .sorted { $0.value.1 != $1.value.1 ? $0.value.1 > $1.value.1 : $0.key < $1.key }
            .map { (String($0.key.split(separator: "\u{1}", maxSplits: 1)[1]), $0.value.0) }
    }

    var summary: Summary {
        Summary(transactions: rows.count, wallets: wallets.count, categories: categories.count)
    }

    // MARK: Reading

    static func parse(_ text: String) throws -> CSVImport {
        let text = text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
        guard let firstLine = text.split(whereSeparator: \.isNewline).first else { throw Failure.empty }
        let separator: Character = firstLine.count(where: { $0 == ";" }) > firstLine.count(where: { $0 == "," })
            ? ";"
            : ","
        let table = records(text, separator: separator)
        guard let header = table.first?.map({ $0.trimmingCharacters(in: .whitespaces).lowercased() }) else {
            throw Failure.empty
        }
        let body = table.dropFirst().filter { $0.contains { !$0.isEmpty } }
        let rows: [Row]
        if header.contains("outcomeaccountname"), header.contains("incomeaccountname") {
            rows = body.compactMap { zenMoney(Dictionary(zip(header, $0), uniquingKeysWith: { first, _ in first })) }
        } else if header.contains("type"), header.contains("amount"), header.contains("wallet") {
            rows = body.compactMap { xpenses(Dictionary(zip(header, $0), uniquingKeysWith: { first, _ in first })) }
        } else {
            throw Failure.unknownFormat
        }
        guard !rows.isEmpty else { throw Failure.empty }
        return CSVImport(rows: rows)
    }

    /// RFC 4180 records: quoted fields may hold separators, doubled quotes and line breaks.
    static func records(_ text: String, separator: Character) -> [[String]] {
        var records = [[String]]()
        var record = [String]()
        var field = ""
        var quoted = false
        var iterator = text.makeIterator()
        var pending: Character?
        while let character = pending ?? iterator.next() {
            pending = nil
            if quoted {
                if character == "\"" {
                    let next = iterator.next()
                    if next == "\"" {
                        field.append("\"")
                    } else {
                        quoted = false
                        pending = next
                    }
                } else {
                    field.append(character)
                }
            } else if character == "\"", field.isEmpty {
                quoted = true
            } else if character == separator {
                record.append(field)
                field = ""
            } else if character.isNewline {
                record.append(field)
                records.append(record)
                record = []
                field = ""
            } else {
                field.append(character)
            }
        }
        if !field.isEmpty || !record.isEmpty {
            record.append(field)
            records.append(record)
        }
        return records
    }

    static func date(_ text: String?) -> Date? {
        guard let text = text?.trimmingCharacters(in: .whitespaces), !text.isEmpty else { return nil }
        return iso.date(from: text) ?? dayAndTime.date(from: text) ?? day.date(from: text).map {
            calendar.date(bySettingHour: 12, minute: 0, second: 0, of: $0) ?? $0
        }
    }

    /// A ZenMoney row: an expense spends from the outcome account, an income comes to the income account, and a
    /// row with both amounts in different accounts is a transfer. Categories are tags like "food / groceries";
    /// the first tag's parent becomes the category and its child goes to the note.
    private static func zenMoney(_ fields: [String: String]) -> Row? {
        let outcome = number(fields["outcome"]) ?? 0
        let income = number(fields["income"]) ?? 0
        let from = fields["outcomeaccountname"] ?? ""
        let to = fields["incomeaccountname"] ?? ""
        let fromCurrency = (fields["outcomecurrencyshorttitle"] ?? "").lowercased()
        let toCurrency = (fields["incomecurrencyshorttitle"] ?? "").lowercased()
        guard let date = zenDate(fields["date"], created: fields["createddate"]) else { return nil }

        let tag = (fields["categoryname"] ?? "").split(separator: ",").first.map(String.init) ?? ""
        let parts = tag.split(separator: "/").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let comment = (fields["comment"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let payee = (fields["payee"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let note = (parts.dropFirst() + [comment.isEmpty ? payee : comment])
            .filter { !$0.isEmpty }
            .joined(separator: " · ")

        if outcome > 0, income > 0, from != to, !from.isEmpty, !to.isEmpty {
            return Row(
                date: date, type: .transfer, amount: outcome, wallet: from, currency: fromCurrency,
                toWallet: to, toAmount: income, toCurrency: toCurrency, note: note,
            )
        }
        if outcome > 0, !from.isEmpty {
            return Row(
                date: date, type: .expense, amount: outcome - (from == to ? income : 0), wallet: from,
                currency: fromCurrency, category: parts.first, note: note,
            )
        }
        if income > 0, !to.isEmpty {
            return Row(
                date: date, type: .income, amount: income, wallet: to, currency: toCurrency, category: parts.first,
                note: note,
            )
        }
        return nil
    }

    /// A row of xpenses' own export.
    private static func xpenses(_ fields: [String: String]) -> Row? {
        guard let type = TransactionType(rawValue: (fields["type"] ?? "").lowercased()),
              let amount = number(fields["amount"]), amount > 0,
              let wallet = fields["wallet"], !wallet.isEmpty,
              let date = date(fields["date"])
        else { return nil }
        let category = fields["category"].flatMap { $0.isEmpty ? nil : $0 }
        let toWallet = fields["to wallet"].flatMap { $0.isEmpty ? nil : $0 }
        return Row(
            date: date,
            type: type == .transfer && toWallet == nil ? .expense : type,
            amount: amount,
            wallet: wallet,
            currency: (fields["currency"] ?? "usd").lowercased(),
            category: type == .transfer ? nil : category,
            toWallet: type == .transfer ? toWallet : nil,
            toAmount: type == .transfer ? number(fields["to amount"]) ?? amount : nil,
            note: fields["note"] ?? "",
        )
    }

    private static func number(_ text: String?) -> Double? {
        guard let text = text?.trimmingCharacters(in: .whitespaces), !text.isEmpty else { return nil }
        return Double(text.replacing(" ", with: "").replacing(",", with: "."))
    }

    private static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = format
        return formatter
    }

    /// ZenMoney keeps only the day; the time comes from when the row was created, so that a day keeps its order.
    private static func zenDate(_ text: String?, created: String?) -> Date? {
        guard let text, let day = day.date(from: text.trimmingCharacters(in: .whitespaces)) else { return nil }
        guard let created = created.flatMap({ dayAndTime.date(from: $0) }) else {
            return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day)
        }
        let time = calendar.dateComponents([.hour, .minute, .second], from: created)
        return calendar.date(
            bySettingHour: time.hour ?? 12,
            minute: time.minute ?? 0,
            second: time.second ?? 0,
            of: day,
        )
    }

    // MARK: Writing

    /// Adds the file's transactions, with the wallets, categories and currencies they need. `replace` first
    /// deletes every transaction, wallet and category. Wallet balances add up the imported transactions.
    @MainActor @discardableResult func apply(replace: Bool, context: ModelContext) -> Summary {
        if replace {
            // Deleted in a context of their own, as `Ledger.removeExamples` explains.
            let other = ModelContext(context.container)
            try? other.delete(model: WalletTransaction.self)
            try? other.delete(model: Wallet.self)
            try? other.delete(model: Category.self)
            try? other.save()
            UserDefaults.shared.set(false, forKey: "example")
            UserDefaults.shared.removeObject(forKey: "exampleBalances")
        }

        let defaults = Dictionary(
            [DynamicCurrency].default.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first },
        )
        var currencies = Set(((try? context.fetch(FetchDescriptor<DynamicCurrency>())) ?? []).map(\.id))
        func currency(_ code: String) -> String {
            let code = code.lowercased()
            if !currencies.contains(code), let known = defaults[code] {
                context.insert(known)
                currencies.insert(code)
            }
            return currencies.contains(code) ? code : "usd"
        }

        var existingWallets = (try? context.fetch(FetchDescriptor<Wallet>(sortBy: [SortDescriptor(\.order)]))) ?? []
        var walletIDs = [String: Wallet]()
        for wallet in existingWallets {
            walletIDs[wallet.name.localized.lowercased()] = wallet
        }
        var newWallets = 0
        for (name, code) in wallets where walletIDs[name.lowercased()] == nil {
            let wallet = Wallet(
                name: name,
                currencyID: currency(code),
                balance: 0,
                isDefault: !existingWallets.contains(where: \.isDefault),
                iconID: nil,
                order: (existingWallets.map(\.order).max() ?? -1) + 1,
            )
            context.insert(wallet)
            existingWallets.append(wallet)
            walletIDs[name.lowercased()] = wallet
            newWallets += 1
        }

        var existingCategories = (try? context.fetch(FetchDescriptor<Category>())) ?? []
        var categoryIDs = [String: Category]()
        func key(_ name: String, _ type: CategoryType) -> String { "\(type.rawValue):\(name.lowercased())" }
        for category in existingCategories {
            categoryIDs[key(category.name.localized, category.type)] = category
        }
        var newCategories = 0
        for (name, type) in categories where categoryIDs[key(name, type)] == nil {
            let icon = CategoryGuess.icon(for: name, type: type)
            let category = Category(
                name: name,
                icon: icon,
                color: CategoryGuess.color(for: icon),
                type: type,
                order: (existingCategories.map(\.order).max() ?? -1) + 1,
            )
            context.insert(category)
            existingCategories.append(category)
            categoryIDs[key(name, type)] = category
            newCategories += 1
        }

        for row in rows {
            guard let wallet = walletIDs[row.wallet.lowercased()] else { continue }
            let to = row.toWallet.flatMap { walletIDs[$0.lowercased()] }
            let category = row.category.flatMap { categoryIDs[key($0, row.type == .income ? .income : .expense)] }
            context.insert(WalletTransaction(
                timestamp: row.date,
                comment: row.note,
                categoryID: row.type == .transfer ? nil : category?.id,
                walletID: wallet.id,
                transferWalletID: to?.id,
                amount: row.amount,
                transferAmount: row.type == .transfer ? row.toAmount ?? row.amount : 0,
                type: row.type,
            ))
            switch row.type {
            case .expense: wallet.balance -= row.amount
            case .income: wallet.balance += row.amount
            case .transfer:
                wallet.balance -= row.amount
                to?.balance += row.toAmount ?? row.amount
            }
        }
        for wallet in existingWallets {
            wallet.balance = (wallet.balance * 1e8).rounded() / 1e8
        }
        // The rating prompt counts the user's transactions; imported ones were not added here.
        let count = (try? context.fetchCount(FetchDescriptor<WalletTransaction>(predicate: #Predicate { !$0.example })))
            ?? 0
        let asked = UserDefaults.shared.integer(forKey: "reviewAskedAt")
        UserDefaults.shared.set(max(asked, [5, 25, 100].last { count >= $0 } ?? 0), forKey: "reviewAskedAt")
        Ledger.commit(context)
        return Summary(transactions: rows.count, wallets: newWallets, categories: newCategories)
    }
}

// MARK: - CategoryGuess

/// An icon and a colour for an imported category, from words in its name in English or Russian.
enum CategoryGuess {
    private static let words: [(CategoryIcon, [String])] = [
        (.basket, ["продукт", "grocer", "супермаркет", "supermarket"]),
        (.forkKnife, ["еда", "food", "ресторан", "restaurant", "кафе", "cafe", "доставк", "delivery", "обед", "lunch"]),
        (.bus, ["метро", "metro", "автобус", "bus"]),
        (.carSide, ["транспорт", "transport", "такси", "taxi", "авто", "car", "бензин", "fuel"]),
        (.creditcard, ["подписк", "subscri"]),
        (.pill, ["аптек", "pharm", "врач", "doctor", "здоров", "health", "психолог", "массаж", "medic"]),
        (.tshirt, ["вещи", "одежд", "cloth", "shop"]),
        (.wineglass, ["алкогол", "alcohol", "бар", "bar", "вино", "wine"]),
        (.gift, ["подар", "gift"]),
        (.airplane, ["билет", "ticket", "авиа", "flight", "отель", "hotel", "travel", "путешеств"]),
        (.house, ["квартир", "аренд", "rent", "home", "дом", "коммунал", "util"]),
        (.gamecontroller, ["игр", "game", "развлеч", "entertain", "кино", "cinema"]),
        (.dollarsign, ["зп", "зарплат", "salary", "доход"]),
        (.percent, ["корректир", "adjust", "налог", "tax", "кэшбек", "cashback", "возврат", "refund"]),
        (.banknote, ["авито", "продаж", "sale", "freelance", "фриланс"]),
        (.flame, ["зал", "gym", "спорт", "sport"]),
        (.simcard, ["связь", "телефон", "phone", "интернет", "internet", "обучен", "educat"]),
    ]

    static func icon(for name: String, type: CategoryType) -> CategoryIcon {
        let name = name.lowercased()
        return words.first { $0.1.contains { name.contains($0) } }?.0 ?? (type == .income ? .banknote : .creditcard)
    }

    static func color(for icon: CategoryIcon) -> Color {
        let hex =
            switch icon {
            case .basket: 0xFF9F2E
            case .forkKnife: 0xFF4F9A
            case .bus,
                 .carSide: 0x3B82F6
            case .creditcard: 0x14B8A6
            case .pill: 0xEF4444
            case .tshirt: 0x8B5CF6
            case .wineglass: 0xA855F7
            case .gift: 0xF43F5E
            case .airplane: 0x6366F1
            case .house: 0x06B6D4
            case .gamecontroller: 0xFF5B6B
            case .banknote,
                 .dollarsign: 0x14C27A
            case .percent: 0x64748B
            case .flame: 0xF97316
            case .simcard: 0x0EA5E9
            case .scooter: 0x22C55E
            }
        return Color(hex: hex)
    }
}
