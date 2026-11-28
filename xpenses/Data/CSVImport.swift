// CSVImport.swift

import SwiftData
import SwiftUI

// MARK: - CSVImport

/// Transactions read from a CSV file: xpenses' own export or a ZenMoney dump. Wallets, categories and currencies
/// come from the file too. Free: switching from another app should not cost anything.
struct CSVImport {
    /// Types of xpenses' own rows that describe a wallet, a category or a custom currency rather than a transaction.
    enum Kind {
        static let wallet = "wallet"
        static let category = "category"
        static let currency = "currency"
    }

    /// Words in a wallet row's note.
    enum Flag {
        static let `default` = "default"
        static let archived = "archived"
    }

    /// A wallet as the exporting device had it: the balance holds what no transaction explains, such as a starting
    /// balance typed into the wallet editor.
    struct WalletInfo: Equatable {
        var name: String
        var currency: String
        var balance: Double
        /// A built-in icon's name or a custom icon's PNG.
        var icon: Icon?
        var isDefault = false
        var archived = false
    }

    enum Icon: Equatable {
        case builtIn(String)
        case custom(Data)
    }

    struct CategoryInfo: Equatable {
        var name: String
        var parent: String?
        var type: CategoryType
        var icon: CategorySymbol?
        var color: Int?
    }

    struct CurrencyInfo: Equatable {
        var code: String
        var name: String
        var symbol: String?
    }

    struct Row: Equatable {
        var date: Date
        var type: TransactionType
        var amount: Double
        var wallet: String
        var currency: String
        var category: String?
        var subcategory: String?
        var toWallet: String?
        var toAmount: Double?
        var toCurrency: String?
        var note = ""
    }

    struct Summary: Equatable {
        let transactions: Int
        let wallets: Int
        let categories: Int
        /// Transactions already in the app that the file put into a subcategory.
        var updated = 0
    }

    enum Failure: Error {
        case unknownFormat
        case empty
    }

    private static let day = formatter("yyyy-MM-dd")
    private static let dayAndTime = formatter("yyyy-MM-dd HH:mm:ss")
    private static let iso = ISO8601DateFormatter()

    let rows: [Row]
    var walletInfo = [WalletInfo]()
    var categoryInfo = [CategoryInfo]()
    var currencyInfo = [CurrencyInfo]()

    /// Wallet names with their currency codes: the file's wallet rows in their order, then the rest, the most used
    /// first.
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
        let listed = Set(walletInfo.map { $0.name.lowercased() })
        return walletInfo.map { ($0.name, $0.currency) } + uses.keys
            .filter { !listed.contains($0.lowercased()) }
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
        let listed = categoryInfo.filter { $0.parent == nil }
        let keys = Set(listed.map { "\($0.type.rawValue)\u{1}\($0.name.lowercased())" })
        return listed.map { ($0.name, $0.type) } + uses
            .filter { entry in
                let parts = entry.key.split(separator: "\u{1}", maxSplits: 1)
                return !keys.contains("\(parts[0])\u{1}\(parts[1].lowercased())")
            }
            .sorted { $0.value.1 != $1.value.1 ? $0.value.1 > $1.value.1 : $0.key < $1.key }
            .map { (String($0.key.split(separator: "\u{1}", maxSplits: 1)[1]), $0.value.0) }
    }

    /// Subcategory names with their parent and type, in the order they first appear.
    var subcategories: [(name: String, parent: String, type: CategoryType)] {
        var seen = Set<String>()
        var list = [(name: String, parent: String, type: CategoryType)]()
        for info in categoryInfo {
            guard let parent = info.parent,
                  seen.insert("\(info.type.rawValue)\u{1}\(parent.lowercased())\u{1}\(info.name.lowercased())")
                    .inserted
            else { continue }
            list.append((info.name, parent, info.type))
        }
        for row in rows {
            guard let parent = row.category, let name = row.subcategory, row.type != .transfer else { continue }
            let type: CategoryType = row.type == .income ? .income : .expense
            guard seen.insert("\(type.rawValue)\u{1}\(parent.lowercased())\u{1}\(name.lowercased())").inserted
            else { continue }
            list.append((name, parent, type))
        }
        return list
    }

    var summary: Summary {
        Summary(transactions: rows.count, wallets: wallets.count, categories: categories.count + subcategories.count)
    }

    /// "food / groceries" → ("food", "groceries"); a name without a slash has no subcategory.
    static func categoryPath(_ text: String) -> (category: String?, subcategory: String?) {
        let parts = text.split(separator: "/").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        return (parts.first, parts.count > 1 ? parts[1] : nil)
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
        let fields = body.map { Dictionary(zip(header, $0), uniquingKeysWith: { first, _ in first }) }
        var file: CSVImport
        if header.contains("outcomeaccountname"), header.contains("incomeaccountname") {
            file = CSVImport(rows: fields.compactMap(zenMoney))
        } else if header.contains("type"), header.contains("amount"), header.contains("wallet") {
            file = CSVImport(rows: fields.compactMap(xpenses))
            for fields in fields {
                file.readDescription(fields)
            }
        } else {
            throw Failure.unknownFormat
        }
        guard !file.rows.isEmpty || !file.walletInfo.isEmpty || !file.categoryInfo.isEmpty else {
            throw Failure.empty
        }
        return file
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

    private static func icon(_ text: String) -> Icon? {
        guard !text.isEmpty else { return nil }
        guard text.hasPrefix("data:") else { return .builtIn(text) }
        guard let comma = text.firstIndex(of: ","),
              let data = Data(base64Encoded: String(text[text.index(after: comma)...]))
        else { return nil }
        return .custom(data)
    }

    /// A ZenMoney row: an expense spends from the outcome account, an income comes to the income account, and a
    /// row with both amounts in different accounts is a transfer. Categories are tags like "food / groceries";
    /// the first tag's parent becomes the category and its child the subcategory.
    private static func zenMoney(_ fields: [String: String]) -> Row? {
        let outcome = number(fields["outcome"]) ?? 0
        let income = number(fields["income"]) ?? 0
        let from = fields["outcomeaccountname"] ?? ""
        let to = fields["incomeaccountname"] ?? ""
        let fromCurrency = (fields["outcomecurrencyshorttitle"] ?? "").lowercased()
        let toCurrency = (fields["incomecurrencyshorttitle"] ?? "").lowercased()
        guard let date = zenDate(fields["date"], created: fields["createddate"]) else { return nil }

        let tag = (fields["categoryname"] ?? "").split(separator: ",").first.map(String.init) ?? ""
        let path = categoryPath(tag)
        let comment = (fields["comment"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let payee = (fields["payee"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let note = comment.isEmpty ? payee : comment

        if outcome > 0, income > 0, from != to, !from.isEmpty, !to.isEmpty {
            return Row(
                date: date, type: .transfer, amount: outcome, wallet: from, currency: fromCurrency,
                toWallet: to, toAmount: income, toCurrency: toCurrency, note: note,
            )
        }
        if outcome > 0, !from.isEmpty {
            return Row(
                date: date, type: .expense, amount: outcome - (from == to ? income : 0), wallet: from,
                currency: fromCurrency, category: path.category, subcategory: path.subcategory, note: note,
            )
        }
        if income > 0, !to.isEmpty {
            return Row(
                date: date, type: .income, amount: income, wallet: to, currency: toCurrency, category: path.category,
                subcategory: path.subcategory, note: note,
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
        let path = categoryPath(fields["category"] ?? "")
        let toWallet = fields["to wallet"].flatMap { $0.isEmpty ? nil : $0 }
        return Row(
            date: date,
            type: type == .transfer && toWallet == nil ? .expense : type,
            amount: amount,
            wallet: wallet,
            currency: (fields["currency"] ?? "usd").lowercased(),
            category: type == .transfer ? nil : path.category,
            subcategory: type == .transfer ? nil : path.subcategory,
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
    /// deletes every transaction, wallet and category. A new wallet takes the balance, icon and flags of the file's
    /// wallet row when it has one, else adds up the imported transactions; an existing wallet adds them up.
    /// New categories take the file's icon and colour.
    /// A row already in the app (same time, wallet, type and amount) is not added again; when the file gives it a
    /// subcategory, it moves there and the subcategory's name leaves its note, as an earlier import put it there.
    /// `updateOnly` adds nothing: no wallets, categories or transactions, only subcategories for transactions already
    /// here. For giving an earlier import its subcategories without bringing back what was deleted since.
    @MainActor @discardableResult func apply(
        replace: Bool,
        updateOnly: Bool = false,
        context: ModelContext,
    ) -> Summary {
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
        for info in currencyInfo where !updateOnly {
            let id = info.code.lowercased()
            guard !currencies.contains(id), defaults[id] == nil else { continue }
            context.insert(DynamicCurrency(
                id,
                name: info.name,
                currencyCode: info.code,
                symbol: info.symbol,
                abbreviation: nil,
            ))
            currencies.insert(id)
        }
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
        let info = Dictionary(walletInfo.map { ($0.name.lowercased(), $0) }, uniquingKeysWith: { first, _ in first })
        let fileHasDefault = walletInfo.contains(where: \.isDefault)
        var icons = (try? context.fetch(FetchDescriptor<DynamicWalletIcon>())) ?? []
        func icon(_ icon: Icon?) -> DynamicWalletIcon.ID? {
            switch icon {
            case nil:
                return nil
            case .builtIn(let name):
                if let found = icons.first(where: { $0.id == name || $0.imageName == name }) { return found.id }
                guard let known = [DynamicWalletIcon].default.first(where: { $0.id == name }) else { return nil }
                context.insert(known)
                icons.append(known)
                return known.id
            case .custom(let data):
                if let found = icons.first(where: { $0.imageData == data }) { return found.id }
                guard UIImage(data: data) != nil else { return nil }
                let custom = DynamicWalletIcon(name: String(localized: "Custom"), imageData: data)
                context.insert(custom)
                icons.append(custom)
                return custom.id
            }
        }
        var balances = [Wallet.ID: Double]()
        var archive = [Wallet.ID]()
        for (name, code) in wallets where walletIDs[name.lowercased()] == nil && !updateOnly {
            let described = info[name.lowercased()]
            let wallet = Wallet(
                name: name,
                currencyID: currency(code),
                balance: 0,
                isDefault: !existingWallets.contains(where: \.isDefault)
                    && (described?.isDefault ?? !fileHasDefault),
                iconID: icon(described?.icon),
                order: (existingWallets.map(\.order).max() ?? -1) + 1,
            )
            context.insert(wallet)
            existingWallets.append(wallet)
            walletIDs[name.lowercased()] = wallet
            newWallets += 1
            if let described {
                balances[wallet.id] = described.balance
                if described.archived { archive.append(wallet.id) }
            }
        }

        var existingCategories = (try? context.fetch(FetchDescriptor<Category>())) ?? []
        var categoryIDs = [String: Category]()
        func key(_ name: String, _ type: CategoryType) -> String { "\(type.rawValue):\(name.lowercased())" }
        var newCategories = 0
        var parents = replace ? [:] : Subcategories.shared.parents
        var symbols = [Category.ID: String]()
        let isSubcategory = Set(parents.keys)
        for category in existingCategories where !isSubcategory.contains(category.id) {
            categoryIDs[key(category.name.localized, category.type)] = category
        }
        func described(_ name: String, parent: String?, _ type: CategoryType) -> CategoryInfo? {
            categoryInfo.first {
                $0.type == type && $0.name.lowercased() == name.lowercased()
                    && $0.parent?.lowercased() == parent?.lowercased()
            }
        }
        for (name, type) in categories where categoryIDs[key(name, type)] == nil && !updateOnly {
            let described = described(name, parent: nil, type)
            let symbol = described?.icon ?? CategoryGuess.symbol(for: name, type: type)
            let category = Category(
                name: name,
                icon: symbol.stored,
                color: described?.color.map { Color(hex: $0) } ?? CategoryGuess.color(for: symbol),
                type: type,
                order: (existingCategories.map(\.order).max() ?? -1) + 1,
            )
            context.insert(category)
            existingCategories.append(category)
            categoryIDs[key(name, type)] = category
            if symbol != symbol.stored.symbol { symbols[category.id] = symbol.rawValue }
            newCategories += 1
        }

        var subcategoryIDs = [String: Category]()
        func subkey(_ parent: Category, _ name: String) -> String { "\(parent.id):\(name.lowercased())" }
        for category in existingCategories {
            if let parentID = parents[category.id],
               let parent = existingCategories.first(where: { $0.id == parentID })
            {
                subcategoryIDs[subkey(parent, category.name.localized)] = category
            }
        }
        for (name, parentName, type) in subcategories {
            guard let parent = categoryIDs[key(parentName, type)], subcategoryIDs[subkey(parent, name)] == nil,
                  !updateOnly || rows.contains(where: {
                      $0.category?.lowercased() == parentName.lowercased() && $0.subcategory?.lowercased() == name
                          .lowercased()
                  })
            else { continue }
            let described = described(name, parent: parentName, type)
            let subcategory = Category(
                name: name,
                icon: described?.icon?.stored ?? parent.icon,
                color: described?.color.map { Color(hex: $0) } ?? parent.color,
                type: type,
                order: parents.values.count(where: { $0 == parent.id }),
            )
            context.insert(subcategory)
            existingCategories.append(subcategory)
            subcategoryIDs[subkey(parent, name)] = subcategory
            parents[subcategory.id] = parent.id
            if let symbol = described?.icon {
                if symbol != symbol.stored.symbol { symbols[subcategory.id] = symbol.rawValue }
            } else {
                symbols[subcategory.id] = symbols[parent.id] ?? CategorySymbols.shared.symbols[parent.id]
            }
            newCategories += 1
        }
        // Tests import into a context of their own and keep the links out of iCloud.
        if context === Persistence.context {
            for (child, parent) in parents {
                Subcategories.shared.set(child, parent: parent)
            }
            CategorySymbols.shared.update(symbols)
        }

        // Transactions already here, for rows a previous import of the same file added.
        var existing = [String: [WalletTransaction]]()
        func matchKey(_ date: Date, _ wallet: Wallet.ID, _ type: TransactionType, _ amount: Double) -> String {
            "\(Int(date.timeIntervalSince1970.rounded())):\(wallet):\(type.rawValue):\(Int((amount * 100).rounded()))"
        }
        if !replace {
            for transaction in (try? context.fetch(FetchDescriptor<WalletTransaction>())) ?? [] {
                existing[
                    matchKey(transaction.timestamp, transaction.walletID, transaction.type, transaction.amount),
                    default: [],
                ].append(transaction)
            }
        }
        var added = 0
        var updated = 0

        for row in rows {
            guard let wallet = walletIDs[row.wallet.lowercased()] else { continue }
            let to = row.toWallet.flatMap { walletIDs[$0.lowercased()] }
            let parent = row.category.flatMap { categoryIDs[key($0, row.type == .income ? .income : .expense)] }
            let subcategory = parent
                .flatMap { parent in row.subcategory.flatMap { subcategoryIDs[subkey(parent, $0)] } }
            let category = subcategory ?? parent
            let match = matchKey(row.date, wallet.id, row.type, row.amount)
            if var found = existing[match], !found.isEmpty {
                let transaction = found.removeFirst()
                existing[match] = found
                if let subcategory, let parent, transaction.categoryID == parent.id {
                    transaction.categoryID = subcategory.id
                    transaction.comment = Subcategories.remainder(
                        of: transaction.comment,
                        naming: subcategory.name.localized,
                    ) ?? transaction.comment
                    updated += 1
                }
                continue
            }
            guard !updateOnly else { continue }
            added += 1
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
            if let balance = balances[wallet.id] { wallet.balance = balance }
            wallet.balance = (wallet.balance * 1e8).rounded() / 1e8
        }
        // Tests import into a context of their own and keep the archive out of iCloud.
        if context === Persistence.context {
            for id in archive {
                WalletArchive.shared.set(id, archived: true)
            }
        }
        // The rating prompt counts the user's transactions; imported ones were not added here.
        let count = (try? context.fetchCount(FetchDescriptor<WalletTransaction>(predicate: #Predicate { !$0.example })))
            ?? 0
        let asked = UserDefaults.shared.integer(forKey: "reviewAskedAt")
        UserDefaults.shared.set(max(asked, [5, 25, 100].last { count >= $0 } ?? 0), forKey: "reviewAskedAt")
        Ledger.commit(context)
        DiagnosticsLog.shared.record(
            "CSV import \(replace ? "replace" : updateOnly ? "update" : "add"): \(rows.count) rows, "
                + "\(walletInfo.count) wallet rows, \(categoryInfo.count) category rows; added \(added) transactions, "
                + "\(newWallets) wallets, \(newCategories) categories, moved \(updated)",
        )
        return Summary(transactions: added, wallets: newWallets, categories: newCategories, updated: updated)
    }

    /// A wallet, category or currency row of xpenses' own export.
    private mutating func readDescription(_ fields: [String: String]) {
        let type = (fields["type"] ?? "").lowercased().split(separator: " ").map(String.init)
        let icon = (fields["icon"] ?? "").trimmingCharacters(in: .whitespaces)
        switch type.last {
        case Kind.wallet:
            guard let name = fields["wallet"], !name.isEmpty else { return }
            let flags = Set((fields["note"] ?? "").lowercased().split(separator: " ").map(String.init))
            walletInfo.append(WalletInfo(
                name: name,
                currency: (fields["currency"] ?? "usd").lowercased(),
                balance: Self.number(fields["amount"]) ?? 0,
                icon: Self.icon(icon),
                isDefault: flags.contains(Flag.default),
                archived: flags.contains(Flag.archived),
            ))
        case Kind.category:
            let path = Self.categoryPath(fields["category"] ?? "")
            guard let name = path.category, let kind = type.first.flatMap(CategoryType.init(rawValue:)) else {
                return
            }
            let color = (fields["color"] ?? "").trimmingCharacters(in: .whitespaces)
            categoryInfo.append(CategoryInfo(
                name: path.subcategory ?? name,
                parent: path.subcategory == nil ? nil : name,
                type: kind,
                icon: CategorySymbol(rawValue: icon),
                color: color.hasPrefix("#") ? Int(color.dropFirst(), radix: 16) : nil,
            ))
        case Kind.currency:
            let code = (fields["currency"] ?? "").trimmingCharacters(in: .whitespaces)
            guard !code.isEmpty else { return }
            let name = (fields["note"] ?? "").trimmingCharacters(in: .whitespaces)
            currencyInfo.append(CurrencyInfo(
                code: code.uppercased(),
                name: name.isEmpty ? code.uppercased() : name,
                symbol: icon.isEmpty ? nil : icon,
            ))
        default:
            return
        }
    }
}

// MARK: - CategoryGuess

/// An icon and a colour for an imported category, from words in its name in English or Russian. The first match
/// wins, so the narrower list comes first: "coffee" before the "fee" of bank fees, "card" before "car", "booking"
/// before "book", "taxi" before "tax", "кино" before "билет".
enum CategoryGuess {
    private static let words: [(CategorySymbol, [String])] = [
        (.basket, ["продукт", "grocer", "супермаркет", "supermarket"]),
        (.coffee, ["кофе", "coffee", "кофейн"]),
        (.forkKnife, ["еда", "food", "ресторан", "restaurant", "кафе", "cafe", "доставк", "delivery", "обед", "lunch"]),
        (.tram, ["метро", "metro", "трамва", "tram"]),
        (.train, ["поезд", "train", "электрич", "railway"]),
        (.bus, ["автобус", "bus"]),
        (.fuel, ["бензин", "fuel", "заправк", "petrol"]),
        (.parking, ["парковк", "parking"]),
        (.bicycle, ["велосип", "bike", "bicycle"]),
        (.scooter, ["самокат", "scooter", "кикшер"]),
        (.creditcard, ["подписк", "subscri", "card"]),
        (.carSide, ["транспорт", "transport", "такси", "taxi", "авто", "car"]),
        (.pill, ["аптек", "pharm", "лекарств"]),
        (.firstAid, ["врач", "doctor", "здоров", "health", "психолог", "массаж", "medic", "клиник", "clinic"]),
        (.scissors, ["красот", "beauty", "салон", "salon", "парикмах", "hair", "стрижк", "барбер", "barber"]),
        (.tshirt, ["вещи", "одежд", "cloth", "shop"]),
        (.wineglass, ["алкогол", "alcohol", "бар", "bar", "вино", "wine"]),
        (.cake, ["праздн", "party", "день рожд", "birthday", "celebrat"]),
        (.gift, ["подар", "gift"]),
        (.film, ["кино", "cinema", "movie", "фильм"]),
        (.music, ["музык", "music", "концерт", "concert"]),
        (.bed, ["отель", "hotel", "гостиниц", "booking", "airbnb"]),
        (.beach, ["отпуск", "vacation", "holiday"]),
        (.airplane, ["билет", "ticket", "авиа", "flight", "travel", "путешеств"]),
        (.bolt, ["коммунал", "util", "электр", "electric"]),
        (.drop, ["вода", "water"]),
        (.wrench, ["ремонт", "repair"]),
        (.sofa, ["мебел", "furnit"]),
        (.house, ["квартир", "аренд", "rent", "home", "дом"]),
        (.pawprint, ["питом", "pets", "ветерин", "veterin", "животн"]),
        (.family, ["дети", "детск", "ребен", "kids", "child"]),
        (.gamecontroller, ["игр", "game", "развлеч", "entertain"]),
        (.book, ["книг", "book"]),
        (.graduationcap, ["обучен", "educat", "курс", "course", "школ", "school", "универ"]),
        (.laptop, ["техник", "electron", "гаджет", "gadget"]),
        (.dollarsign, ["зп", "зарплат", "salary", "доход"]),
        (.briefcase, ["фриланс", "freelance", "бизнес", "business"]),
        (.chart, ["инвест", "invest", "дивиденд", "dividend"]),
        (.bitcoinsign, ["крипт", "crypto", "bitcoin"]),
        (.shield, ["страхов", "insur"]),
        (.bank, ["налог", "tax", "банк", "bank", "комисс", "fee"]),
        (.refund, ["возврат", "refund"]),
        (.percent, ["корректир", "adjust", "кэшбек", "cashback", "процент", "interest"]),
        (.banknote, ["авито", "продаж", "sale"]),
        (.dumbbell, ["зал", "gym", "спорт", "sport", "фитнес", "fitness"]),
        (.wifi, ["интернет", "internet"]),
        (.simcard, ["связь", "телефон", "phone", "mobile"]),
    ]

    static func symbol(for name: String, type: CategoryType) -> CategorySymbol {
        let name = name.lowercased()
        return words.first { $0.1.contains { name.contains($0) } }?.0 ?? (type == .income ? .banknote : .creditcard)
    }

    /// A newer symbol takes the colour of the icon it falls back to.
    static func color(for symbol: CategorySymbol) -> Color {
        let hex =
            switch symbol.stored {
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
