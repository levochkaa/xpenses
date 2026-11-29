// CSVExport.swift

import SwiftUI
import UniformTypeIdentifiers

// MARK: - CSVExport

/// All transactions as CSV for the share sheet, followed by a row for each custom currency, wallet and category, so
/// that an import on another device brings back balances, icons and colours. Older versions skip those rows: their
/// types are not transaction types.
struct CSVExport: Transferable {
    static let header = "Date,Type,Amount,Currency,Category,Wallet,To wallet,To amount,Note,Icon,Color"

    /// Spreadsheets cut a cell after 32,767 characters; a custom icon is made smaller to fit.
    static let cellLimit = 32000

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { export in
            let csv = export.csv
            DiagnosticsLog.shared.record(
                "CSV export: \(export.library.transactions.count) transactions, \(export.library.wallets.count) wallets, "
                    + "\(csv.utf8.count) bytes",
            )
            return Data(csv.utf8)
        }
        .suggestedFileName("xpenses.csv")
    }

    let library: Library
    var archived: Set<Wallet.ID> = WalletArchive.stored
    /// Icons beyond what the record stores, so the file keeps the symbol the editor shows.
    var symbols: [Category.ID: String] = CategorySymbols.stored

    var csv: String {
        let formatter = ISO8601DateFormatter()
        var lines = [Self.header]
        for transaction in library.transactions.reversed() {
            let wallet = library.wallet(transaction.walletID)
            let to = library.wallet(transaction.transferWalletID)
            lines.append(Self.line(
                date: formatter.string(from: transaction.timestamp),
                type: transaction.type.rawValue,
                amount: TransactionEditor.plain(transaction.amount, digits: 8),
                currency: library.code(of: wallet),
                category: transaction.type == .transfer ? "" : library.categoryPath(transaction.categoryID),
                wallet: wallet?.name.localized ?? "",
                toWallet: to?.name.localized ?? "",
                toAmount: transaction.type == .transfer
                    ? TransactionEditor.plain(transaction.transferAmount ?? 0, digits: 8)
                    : "",
                note: transaction.comment,
            ))
        }

        let builtIn = Set([DynamicCurrency].default.map(\.id))
        var written = Set<String>()
        for wallet in library.wallets {
            guard let currency = library.currency(of: wallet), !builtIn.contains(currency.id),
                  written.insert(currency.id).inserted
            else { continue }
            lines.append(Self.line(
                type: CSVImport.Kind.currency,
                currency: currency.currencyCode,
                note: currency.name,
                icon: currency.symbol ?? "",
            ))
        }

        for wallet in library.wallets {
            var flags = [String]()
            if wallet.isDefault { flags.append(CSVImport.Flag.default) }
            if archived.contains(wallet.id) { flags.append(CSVImport.Flag.archived) }
            lines.append(Self.line(
                type: CSVImport.Kind.wallet,
                amount: TransactionEditor.plain(wallet.balance, digits: 8),
                currency: library.code(of: wallet),
                wallet: wallet.name.localized,
                note: flags.joined(separator: " "),
                icon: library.icon(of: wallet).map(Self.icon) ?? "",
            ))
        }

        for category in library.topCategories {
            for item in [category] + library.subcategories(of: category.id) {
                lines.append(Self.line(
                    type: "\(item.type.rawValue) \(CSVImport.Kind.category)",
                    category: library.categoryPath(item.id),
                    icon: CategorySymbol.of(item.icon, saved: symbols[item.id]).rawValue,
                    color: String(format: "#%06X", item.colorComponents.hex),
                ))
            }
        }
        return lines.joined(separator: "\n")
    }

    /// A built-in icon by name, a custom one as a PNG data URL.
    static func icon(_ icon: DynamicWalletIcon) -> String {
        if let name = icon.imageName { return name }
        guard let data = icon.imageData else { return "" }
        var url = "data:image/png;base64," + data.base64EncodedString()
        if url.count > cellLimit, let image = UIImage(data: data) {
            for side in [96.0, 64.0, 40.0] {
                guard let png = image.preparingThumbnail(of: CGSize(width: side, height: side))?.pngData() else {
                    continue
                }
                url = "data:image/png;base64," + png.base64EncodedString()
                if url.count <= cellLimit { break }
            }
        }
        return url.count <= cellLimit ? url : ""
    }

    static func line(
        date: String = "",
        type: String,
        amount: String = "",
        currency: String = "",
        category: String = "",
        wallet: String = "",
        toWallet: String = "",
        toAmount: String = "",
        note: String = "",
        icon: String = "",
        color: String = "",
    ) -> String {
        [date, type, amount, currency, category, wallet, toWallet, toAmount, note, icon, color]
            .map(escape)
            .joined(separator: ",")
    }

    static func escape(_ value: String) -> String {
        if value.contains(where: { $0 == "," || $0 == "\"" || $0.isNewline }) {
            "\"\(value.replacing("\"", with: "\"\""))\""
        } else {
            value
        }
    }
}
