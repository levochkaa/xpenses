// Components.swift

import SwiftUI

// MARK: - SymbolTile

/// Colored rounded square with a white symbol, like Settings icons.
struct SymbolTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 40

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
            .fill(color.gradient)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.45, weight: .semibold))
                    .foregroundStyle(.white)
                    .symbolRenderingMode(.monochrome)
            }
    }
}

// MARK: - CategoryTile

struct CategoryTile: View {
    let category: Category?
    var size: CGFloat = 40

    var body: some View {
        if let category {
            SymbolTile(symbol: category.icon.filledImage, color: category.color.opacity(1), size: size)
        } else {
            SymbolTile(symbol: "questionmark", color: .gray, size: size)
        }
    }
}

// MARK: - TransactionTile

struct TransactionTile: View {
    @Environment(\.library) private var library

    let transaction: WalletTransaction
    var size: CGFloat = 40

    var body: some View {
        if transaction.type == .transfer {
            SymbolTile(symbol: "arrow.left.arrow.right", color: .brand, size: size)
        } else {
            CategoryTile(category: library.category(transaction.categoryID), size: size)
        }
    }
}

// MARK: - WalletTile

struct WalletTile: View {
    @Environment(\.library) private var library

    let wallet: Wallet?
    var size: CGFloat = 40

    private var isCrypto: Bool {
        guard let code = library.currency(of: wallet)?.currencyCode.uppercased() else { return false }
        return !Locale.commonISOCurrencyCodes.contains(code)
    }

    private var symbol: String {
        if isCrypto { return "bitcoinsign" }
        let name = wallet?.name.lowercased() ?? ""
        if name.contains("cash") || name.contains("налич") { return "banknote.fill" }
        if name.contains("sav") || name.contains("накоп") || name.contains("копил") { return "building.columns.fill" }
        return "creditcard.fill"
    }

    private var color: Color {
        let palette: [Color] = [.brand, .income, .brandOrange, .brandPurple, .brandPink, Color(hex: 0x3B82F6)]
        if isCrypto { return .brandOrange }
        return palette[(wallet?.order ?? 0) % palette.count]
    }

    var body: some View {
        if let image = library.icon(of: wallet)?.optionalImage {
            image
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(.rect(cornerRadius: size * 0.3, style: .continuous))
        } else {
            SymbolTile(symbol: symbol, color: color, size: size)
        }
    }
}

// MARK: - CardBackground

/// Grouped content card.
struct CardBackground: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 26, style: .continuous))
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View { modifier(CardBackground(padding: padding)) }
}

// MARK: - SectionTitle

struct SectionTitle: View {
    let title: LocalizedStringResource
    var action: LocalizedStringResource?
    var perform: (() -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title3.weight(.bold))
            Spacer()
            if let action, let perform {
                Button(action: perform) {
                    Text(action)
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - TransactionRow

/// Row used in lists of transactions.
struct TransactionRow: View {
    @Environment(\.library) private var library

    let transaction: WalletTransaction
    var showsDate = false

    private var primary: String {
        transaction.comment.isEmpty ? library.title(transaction) : transaction.comment
    }

    private var secondary: String {
        var parts = [String]()
        if !transaction.comment.isEmpty { parts.append(library.title(transaction)) }
        if transaction.type != .transfer, let wallet = library.wallet(transaction.walletID) {
            parts.append(wallet.name.localized)
        }
        if showsDate { parts.append(transaction.timestamp.formatted(.dateTime.day().month(.abbreviated))) }
        if parts.isEmpty { parts.append(transaction.timestamp.formatted(date: .omitted, time: .shortened)) }
        return parts.joined(separator: " · ")
    }

    /// The amount in the general currency when the wallet uses another one.
    private var converted: String? {
        let wallet = library.wallet(transaction.walletID)
        guard transaction.type != .transfer,
              library.code(of: wallet).lowercased() != library.general.code.lowercased(),
              let value = library.toGeneral(transaction.rawAmount, wallet: wallet)
        else { return nil }
        return library.money(value, sign: value > 0)
    }

    var body: some View {
        HStack(spacing: 12) {
            TransactionTile(transaction: transaction, size: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(primary)
                    .font(.body.weight(.semibold))
                    .lineLimit(1)
                Text(secondary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text(library.amountText(transaction))
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(transaction.type == .income ? Color.income : .primary)
                if let converted {
                    Text(converted)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        }
        .contentShape(.rect)
    }
}

// MARK: - ProgressBar

struct ProgressBar: View {
    let value: Double
    var color = Color.brand
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(color.opacity(0.18))
                Capsule()
                    .fill(color.gradient)
                    .frame(width: max(height, proxy.size.width * min(max(value, 0), 1)))
            }
        }
        .frame(height: height)
    }
}
