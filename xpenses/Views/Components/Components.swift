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
    @Environment(\.library) private var library

    let category: Category?
    var size: CGFloat = 40

    var body: some View {
        if let category {
            SymbolTile(symbol: library.symbol(of: category).filledImage, color: category.color.opacity(1), size: size)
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
        if !transaction.isAlive {
            Color.clear.frame(width: size, height: size)
        } else if transaction.type == .transfer {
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

    private var color: Color {
        let palette: [Color] = [.brand, .income, .brandOrange, .brandPurple, .brandPink, Color(hex: 0x3B82F6)]
        if Self.isCrypto(wallet, library: library) { return .brandOrange }
        return palette[(wallet?.order ?? 0) % palette.count]
    }

    var body: some View {
        if let image = library.icon(of: wallet).flatMap(WalletIconImages.image) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(.rect(cornerRadius: size * 0.3, style: .continuous))
        } else {
            SymbolTile(symbol: Self.symbol(of: wallet, library: library), color: color, size: size)
        }
    }

    /// The symbol for a wallet without an icon of its own.
    static func symbol(of wallet: Wallet?, library: Library) -> String {
        if isCrypto(wallet, library: library) { return "bitcoinsign" }
        let name = wallet?.name.lowercased() ?? ""
        if name.contains("cash") || name.contains("налич") { return "banknote.fill" }
        if name.contains("sav") || name.contains("накоп") || name.contains("копил") { return "building.columns.fill" }
        return "creditcard.fill"
    }

    private static func isCrypto(_ wallet: Wallet?, library: Library) -> Bool {
        guard let code = library.currency(of: wallet)?.currencyCode.uppercased() else { return false }
        return !Locale.commonISOCurrencyCodes.contains(code)
    }
}

// MARK: - Wallet menu icon

@MainActor extension Image {
    /// A wallet's icon in a menu, which shows only a plain image: its own icon rounded like the tile, else the
    /// tile's symbol.
    init(menuIconOf wallet: Wallet, library: Library) {
        if let image = library.icon(of: wallet).flatMap(WalletIconImages.menuImage) {
            self.init(uiImage: image)
        } else {
            self.init(systemName: WalletTile.symbol(of: wallet, library: library))
        }
    }
}

// MARK: - WalletIconImages

/// Decoded wallet icons. The record keeps PNG data, and decoding it on every redraw of every tile made lists slow.
@MainActor enum WalletIconImages {
    private static var decoded = [String: UIImage]()
    private static var menu = [String: UIImage]()

    static func image(_ icon: DynamicWalletIcon) -> UIImage? {
        guard let data = icon.imageData else { return nil }
        let key = key(icon, data: data)
        if let image = decoded[key] { return image }
        guard let image = UIImage(data: data) else { return nil }
        decoded[key] = image
        return image
    }

    /// 24 pt with the tile's rounded corners, the size a menu shows its images at.
    static func menuImage(_ icon: DynamicWalletIcon) -> UIImage? {
        guard let data = icon.imageData else { return nil }
        let key = key(icon, data: data)
        if let image = menu[key] { return image }
        guard let source = image(icon) else { return nil }
        let side: CGFloat = 24
        let rect = CGRect(x: 0, y: 0, width: side, height: side)
        let image = UIGraphicsImageRenderer(size: rect.size)
            .image { _ in
                UIBezierPath(roundedRect: rect, cornerRadius: side * 0.3).addClip()
                let scale = max(side / source.size.width, side / source.size.height)
                let size = CGSize(width: source.size.width * scale, height: source.size.height * scale)
                source.draw(in: CGRect(
                    x: (side - size.width) / 2,
                    y: (side - size.height) / 2,
                    width: size.width,
                    height: size.height,
                ))
            }
            .withRenderingMode(.alwaysOriginal)
        menu[key] = image
        return image
    }

    /// Changes with the image: the id stays when a custom icon's picture is replaced.
    private static func key(
        _ icon: DynamicWalletIcon,
        data: Data,
    ) -> String { "\(icon.id)#\(data.count)#\(data.suffix(256).hashValue)" }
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

    /// The wallet's currency code when it is not the main currency.
    private var foreignCode: String? {
        guard transaction.type != .transfer else { return nil }
        let code = library.code(of: library.wallet(transaction.walletID))
        return code.lowercased() == library.general.code.lowercased() ? nil : code
    }

    private var primary: String {
        transaction.comment.isEmpty ? library.title(transaction) : transaction.comment
    }

    private var secondary: String {
        var parts = [String]()
        if !transaction.comment.isEmpty { parts.append(library.title(transaction)) }
        if transaction.type != .transfer, let wallet = library.wallet(transaction.walletID) {
            parts.append(library.name(of: wallet) ?? "")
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
        if transaction.isAlive { row }
    }

    private var row: some View {
        HStack(spacing: 12) {
            TransactionTile(transaction: transaction, size: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(primary)
                    .font(.body.weight(.semibold))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 6) {
                    Text(secondary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    if let foreignCode {
                        CurrencyTag(code: foreignCode)
                    }
                }
            }
            Spacer(minLength: 8)
            if transaction.type == .transfer {
                transferAmounts
            } else {
                amounts
            }
        }
        .contentShape(.rect)
    }

    private var amounts: some View {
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

    /// What reached the receiving wallet on top, what left the sending one under it, each in its wallet's currency.
    private var transferAmounts: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(library.money(
                transaction.transferAmount ?? transaction.amount,
                wallet: library.wallet(transaction.transferWalletID),
            ))
            .foregroundStyle(.primary)
            Text(library.money(-transaction.amount, wallet: library.wallet(transaction.walletID)))
                .foregroundStyle(.secondary)
        }
        .font(.body.weight(.semibold))
        .monospacedDigit()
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

// MARK: - CurrencyTag

/// The currency stamp, the app's motif (DESIGN.md): a code in a small stamped tag wherever money is
/// not in the main currency.
struct CurrencyTag: View {
    let code: String
    /// White stamp for ink-filled surfaces.
    var onFill = false

    var body: some View {
        Text(verbatim: code.uppercased())
            .font(.system(size: 11, weight: .heavy, design: .rounded))
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .foregroundStyle(onFill ? Color.white : Color.brand)
            .overlay {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(onFill ? Color.white.opacity(0.75) : Color.brand, lineWidth: 1.2)
            }
            .accessibilityLabel(Text(verbatim: code))
    }
}
