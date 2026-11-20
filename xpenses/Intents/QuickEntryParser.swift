// QuickEntryParser.swift

import Foundation
import FoundationModels

/// Turns a phrase like "coffee 4.5", "taxi 12$" or "зарплата 120000" into a transaction draft.
/// Keyword rules always run; on devices with Apple Intelligence the on-device model refines the
/// category and the note.
@MainActor enum QuickEntryParser {
    struct Result: Equatable {
        var draft: TransactionDraft
        var usedModel: Bool
    }

    @Generable struct Generated {
        @Guide(description: "The amount of money as a positive number, without a currency") var amount: Double
        @Guide(description: "True only when money was received: salary, refund, gift received, income")
        var isIncome: Bool
        @Guide(description: "Exactly one category name copied from the list in the instructions, or an empty string")
        var category: String
        @Guide(
            description: "Usually empty. Only details the phrase gives beyond the amount, the currency and the category, such as a shop or a person, in the language of the phrase",
        ) var note: String
    }

    // MARK: - Keyword rules

    private static let incomeWords = [
        "salary", "income", "paycheck", "wage", "bonus", "refund", "received", "got paid", "earned", "freelance",
        "cashback",
        "dividend",
        "зарплата", "зп", "аванс", "доход", "получил", "получила", "премия", "возврат", "кэшбэк", "фриланс", "дивиденд",
    ]

    /// Raw default category names (as stored) → words that point to them.
    private static let synonyms: [String: [String]] = [
        "Eating out": [
            "coffee",
            "cafe",
            "café",
            "restaurant",
            "lunch",
            "dinner",
            "breakfast",
            "pizza",
            "sushi",
            "burger",
            "bar",
            "beer",
            "latte",
            "tea",
            "snack",
            "кофе",
            "кафе",
            "ресторан",
            "обед",
            "ужин",
            "завтрак",
            "пицца",
            "суши",
            "бургер",
            "бар",
            "пиво",
            "латте",
            "чай",
            "шаурма",
        ],
        "Groceries": [
            "grocery",
            "groceries",
            "supermarket",
            "market",
            "food",
            "milk",
            "bread",
            "fruit",
            "vegetables",
            "bakery",
            "продукты",
            "магазин",
            "супермаркет",
            "еда",
            "молоко",
            "хлеб",
            "фрукты",
            "овощи",
            "пятерочка",
            "пятёрочка",
            "перекресток",
            "вкусвилл",
        ],
        "Transport": [
            "taxi",
            "uber",
            "lyft",
            "bolt",
            "bus",
            "metro",
            "subway",
            "train",
            "fuel",
            "gas",
            "petrol",
            "parking",
            "ticket",
            "scooter",
            "такси",
            "метро",
            "автобус",
            "бензин",
            "парковка",
            "транспорт",
            "электричка",
            "самокат",
            "поезд",
        ],
        "Home": [
            "rent",
            "utilities",
            "electricity",
            "internet",
            "water",
            "furniture",
            "mortgage",
            "аренда",
            "квартира",
            "коммуналка",
            "жкх",
            "интернет",
            "свет",
            "вода",
            "мебель",
            "ипотека",
        ],
        "Cloths": [
            "clothes",
            "shoes",
            "sneakers",
            "jacket",
            "shirt",
            "t-shirt",
            "jeans",
            "dress",
            "одежда",
            "обувь",
            "кроссовки",
            "куртка",
            "рубашка",
            "футболка",
            "джинсы",
            "платье",
        ],
        "Clothes": [
            "clothes",
            "shoes",
            "sneakers",
            "jacket",
            "shirt",
            "t-shirt",
            "jeans",
            "dress",
            "одежда",
            "обувь",
            "кроссовки",
            "куртка",
            "рубашка",
            "футболка",
            "джинсы",
            "платье",
        ],
        "Entertainment": [
            "movie",
            "cinema",
            "concert",
            "game",
            "games",
            "theatre",
            "theater",
            "bowling",
            "museum",
            "party",
            "кино",
            "концерт",
            "игры",
            "игра",
            "театр",
            "боулинг",
            "музей",
            "вечеринка",
        ],
        "Subscriptions": [
            "subscription",
            "netflix",
            "spotify",
            "apple music",
            "icloud",
            "youtube",
            "chatgpt",
            "claude",
            "telegram premium",
            "подписка",
            "яндекс плюс",
            "кинопоиск",
        ],
        "Salary": ["salary", "paycheck", "wage", "зарплата", "зп", "аванс"],
    ]

    private static let currencyHints: [String: String] = [
        "$": "usd", "usd": "usd", "dollar": "usd", "dollars": "usd", "долл": "usd", "бакс": "usd",
        "€": "eur", "eur": "eur", "euro": "eur", "euros": "eur", "евро": "eur",
        "₽": "rub", "rub": "rub", "руб": "rub",
        "£": "gbp", "gbp": "gbp", "₺": "try", "₸": "kzt", "₴": "uah", "грн": "uah", "₾": "gel", "лари": "gel",
        "usdt": "usdt", "btc": "btc", "eth": "eth", "ton": "ton",
    ]

    // MARK: - On-device model

    static var modelAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability { return true }
        return false
    }

    static func parse(_ text: String, library: Library, useModel: Bool = true) async -> Result? {
        guard var draft = heuristic(text, library: library) else { return nil }
        var usedModel = false
        if useModel, let generated = await model(text, library: library) {
            usedModel = true
            if draft.amount <= 0, generated.amount > 0 { draft.amount = generated.amount }
            if generated.isIncome { draft.type = .income }
            let pool = library.categories.filter { $0.type.rawValue == draft.type.rawValue }
            let picked = generated.category.lowercased()
            // The model may only refine the category: a subcategory of the one the words named, or any when the
            // words named none.
            if let category = pool.first(where: {
                ($0.name.localized.lowercased() == picked || $0.name.lowercased() == picked
                    || library.categoryName($0.id)?.lowercased() == picked)
                    && (draft.categoryID == nil || library.parent(of: $0.id)?.id == draft.categoryID)
            }) {
                draft.categoryID = category.id
            }
            // A note only when the phrase says more than the amount and the category.
            let note = generated.note.trimmingCharacters(in: .whitespacesAndNewlines)
            let named = library.categoryName(draft.categoryID)?.lowercased() ?? ""
            if !draft.comment.isEmpty, !note.isEmpty, !named.contains(note.lowercased()) {
                draft.comment = note.prefix(1).uppercased() + note.dropFirst()
            }
        }
        guard draft.amount > 0 else { return nil }
        return Result(draft: draft, usedModel: usedModel)
    }

    static func heuristic(_ text: String, library: Library) -> TransactionDraft? {
        let lower = text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !lower.isEmpty else { return nil }

        var draft = TransactionDraft()
        var remainder = lower

        // Amount: "4.5", "4,50", "1 200", "12k"
        let pattern = #"(\d{1,3}(?:[   ]\d{3})+|\d+)(?:[.,](\d{1,2}))?\s*(k|к|тыс)?"#
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(in: lower, range: NSRange(lower.startIndex..., in: lower)),
           let whole = Range(match.range(at: 1), in: lower)
        {
            var value = Double(lower[whole].filter(\.isNumber)) ?? 0
            if let fraction = Range(match.range(at: 2), in: lower) {
                value += (Double("0." + lower[fraction]) ?? 0)
            }
            if Range(match.range(at: 3), in: lower) != nil { value *= 1000 }
            draft.amount = value
            if let full = Range(match.range, in: lower) { remainder.removeSubrange(full) }
        }

        if lower.hasPrefix("+") || incomeWords.contains(where: { lower.contains($0) }) {
            draft.type = .income
        }

        let words = Set(lower.split(whereSeparator: { !$0.isLetter && $0 != "-" }).map(String.init))

        // Currency → a wallet in that currency.
        var currencyWords = [String]()
        for (hint, code) in currencyHints {
            let found = hint.allSatisfy(\.isLetter)
                ? words.contains(hint) || words.contains { $0.hasPrefix(hint) && hint.count >= 3 }
                : lower.contains(hint)
            guard found else { continue }
            currencyWords.append(hint)
            if let wallet = library.activeWallets.first(where: { $0.isDefault && $0.currencyID == code })
                ?? library.activeWallets.first(where: { $0.currencyID == code })
            {
                draft.walletID = wallet.id
            }
        }
        if draft.walletID == nil { draft.walletID = library.defaultWallet?.id }

        // Category: a subcategory's name first, as it says more, then a category's name, then synonyms.
        let pool = library.categories.filter { $0.type.rawValue == draft.type.rawValue }
        let subcategories = pool.filter { library.parent(of: $0.id) != nil }
        let top = pool.filter { library.parent(of: $0.id) == nil }
        func names(_ category: Category) -> [String] {
            Array(Set([category.name.localized.lowercased(), category.name.lowercased()]))
        }
        func mentions(_ phrase: String) -> Bool {
            phrase.contains(" ") ? lower.contains(phrase) : words.contains { matches($0, phrase) }
        }
        var spoken = [String]()
        if let category = subcategories.first(where: { names($0).contains(where: mentions) })
            ?? top.first(where: { names($0).contains(where: mentions) })
            ?? top.first(where: { (synonyms[$0.name] ?? []).contains(where: mentions) })
        {
            draft.categoryID = category.id
            for named in [category] + [library.parent(of: category.id)].compactMap(\.self) {
                spoken += names(named)
            }
        }

        // Note: what is left without the amount, the currency and the category's own name. "40 food" is 40 in Food
        // with no note; "coffee 4.5" keeps "Coffee", which says more than Eating out.
        for word in currencyWords {
            remainder = remainder.replacing(word, with: " ")
        }
        for phrase in spoken where phrase.contains(" ") {
            remainder = remainder.replacing(phrase, with: " ")
        }
        let note = remainder
            .replacing("+", with: " ")
            .split(whereSeparator: \.isWhitespace)
            .filter { token in
                let word = token.lowercased().filter { $0.isLetter || $0 == "-" }
                return !spoken.contains { !$0.contains(" ") && matches(word, $0) }
            }
            .joined(separator: " ")
            .trimmingCharacters(in: .punctuationCharacters.union(.whitespaces))
        if !note.isEmpty, note.contains(where: \.isLetter) {
            draft.comment = note.prefix(1).uppercased() + note.dropFirst()
        }
        return draft
    }

    /// A word names a category in another form: «продуктов» for «продукты», «еду» for «еда», "coffees" for
    /// "coffee".
    static func matches(_ word: String, _ phrase: String) -> Bool {
        guard !word.isEmpty, !phrase.isEmpty else { return false }
        if word == phrase { return true }
        if phrase.count >= 4, word.hasPrefix(phrase) { return true }
        let stem = phrase.dropLast()
        guard stem.count >= 2, word.hasPrefix(stem), phrase.allSatisfy(\.isLetter) else { return false }
        return phrase.count >= 4
            ? word.count <= phrase.count + 2
            : word.count <= phrase.count + 1
    }

    private static func model(_ text: String, library: Library) async -> Generated? {
        guard modelAvailable else { return nil }
        let names = library.categories.compactMap { library.categoryName($0.id) }.joined(separator: ", ")
        let session = LanguageModelSession(instructions: """
        You read a short note a person wrote about money they spent or received and fill in a transaction.
        Categories: \(names).
        Pick the category that fits best; "Food · Groceries" is the subcategory Groceries of Food. Most phrases need no note.
        """)
        do {
            return try await session.respond(to: text, generating: Generated.self).content
        } catch {
            return nil
        }
    }
}
