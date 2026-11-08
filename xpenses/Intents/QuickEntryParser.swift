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
            description: "What the money was for in one to four words, in the language of the phrase. Empty if nothing beyond the amount",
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
            if let category = pool
                .first(where: {
                    $0.name.localized.lowercased() == generated.category.lowercased() || $0.name
                        .lowercased() == generated
                        .category
                        .lowercased()
                })
            {
                draft.categoryID = category.id
            }
            let note = generated.note.trimmingCharacters(in: .whitespacesAndNewlines)
            if !note.isEmpty { draft.comment = note.prefix(1).uppercased() + note.dropFirst() }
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

        // Category: its own name first, then synonyms.
        let pool = library.categories.filter { $0.type.rawValue == draft.type.rawValue }
        func mentions(_ phrase: String) -> Bool {
            if phrase.contains(" ") {
                lower.contains(phrase)
            } else {
                words.contains(phrase) || words.contains { $0.hasPrefix(phrase) && phrase.count >= 4 }
            }
        }
        if let category = pool
            .first(where: { mentions($0.name.localized.lowercased()) || mentions($0.name.lowercased()) })
            ?? pool.first(where: { (synonyms[$0.name] ?? []).contains(where: mentions) })
        {
            draft.categoryID = category.id
        }

        // Note: what is left without the amount and currency.
        for word in currencyWords {
            remainder = remainder.replacing(word, with: " ")
        }
        let note = remainder
            .replacing("+", with: " ")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
            .trimmingCharacters(in: .punctuationCharacters.union(.whitespaces))
        if !note.isEmpty {
            draft.comment = note.prefix(1).uppercased() + note.dropFirst()
        }
        return draft
    }

    private static func model(_ text: String, library: Library) async -> Generated? {
        guard modelAvailable else { return nil }
        let names = library.categories.map(\.name.localized).joined(separator: ", ")
        let session = LanguageModelSession(instructions: """
        You read a short note a person wrote about money they spent or received and fill in a transaction.
        Categories: \(names).
        Pick the category that fits best. Keep the note short.
        """)
        do {
            return try await session.respond(to: text, generating: Generated.self).content
        } catch {
            return nil
        }
    }
}
