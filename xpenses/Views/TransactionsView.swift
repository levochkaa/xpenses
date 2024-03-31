// TransactionsView.swift

import SwiftUI
import SwiftData

struct TransactionsView: View {
    @State private var showAddTransaction = false
    @State private var editTransaction: WalletTransaction?
    @State private var editMode = false
    @State private var selectedTransactions = [WalletTransaction]()
    @State private var query = ""
    
    @Query(sort: \WalletTransaction.timestamp, order: .reverse) private var transactions: [WalletTransaction]
    @Query(sort: \Wallet.order) private var wallets: [Wallet]
    @Query private var categories: [Category]
    
    @Environment(\.modelContext) private var context
    
    private var filteredTransaction: [WalletTransaction] {
        guard !query.isEmpty else { return transactions }
        let query = query.lowercased()
        return transactions
            .filter { trx in
                let wallet = wallets.first { $0.id == trx.walletID }
                let category = categories.first { $0.id == trx.categoryID }
                return trx.comment.lowercased().contains(query)
                || (wallet?.name ?? "no wallet").lowercased().contains(query)
                || (category?.name ?? "no category").lowercased().contains(query) == true
                || "\(trx.amount)".contains(query)
            }
    }
    private var dates: [(Date, [WalletTransaction])] {
        Dictionary(grouping: filteredTransaction, by: { $0.rawDate }).sorted(by: { $0.key > $1.key })
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                if filteredTransaction.isEmpty {
                    ContentUnavailableView(
                        "no transactions available",
                        systemImage: "arrow.left.arrow.right.square",
                        description: Text("create one with a plus button")
                    )
                } else {
                    List {
                        ForEach(dates, id: \.0) { date, transactions in
                            Section {
                                ForEach(transactions) { transaction in
                                    item(transaction)
                                }
                            } header: {
                                if calendar.isDateInToday(date) {
                                    Text("today")
                                } else if calendar.isDateInYesterday(date) {
                                    Text("yesterday")
                                } else {
                                    Text(date, style: .date)
                                }
                            }
                        }
                    }
                }
            }
            .overlay(alignment: .bottom) {
                Button {
                    showAddTransaction = true
                } label: {
                    Circle()
                        .frame(width: 58, height: 58)
                        .overlay {
                            Image(systemName: "plus")
                                .bold()
                                .font(.title)
                                .foregroundStyle(.white)
                        }
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: Text("search transactions..."))
            .sheet(isPresented: $showAddTransaction) {
                TransactionView(transaction: nil)
                    .presentationCornerRadius(30)
            }
            .sheet(item: $editTransaction) { transaction in
                TransactionView(transaction: transaction)
                    .presentationCornerRadius(30)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(editMode ? "done" : "edit") {
                        withAnimation {
                            editMode.toggle()
                            selectedTransactions.removeAll()
                        }
                    }
                    .bold()
                    .disabled(filteredTransaction.isEmpty)
                }
                
                ToolbarItem(placement: .principal) {
                    if selectedTransactions.isEmpty {
                        Text("transactions")
                            .bold()
                    } else {
                        Text(selectedTransactions.count, format: .number)
                            .bold()
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    if editMode {
                        Button("delete", role: .destructive, action: deleteSelectedTransactions)
                            .bold()
                            .tint(.red)
                            .disabled(selectedTransactions.isEmpty)
                    } else {
                        Button(systemImage: "plus") {
                            showAddTransaction = true
                        }
                        .bold()
                    }
                }
            }
        }
    }
    
    func deleteSelectedTransactions() {
        context.delete(models: selectedTransactions)
        withAnimation {
            editMode = false
            selectedTransactions.removeAll()
        }
    }
    
    @ViewBuilder func item(_ transaction: WalletTransaction) -> some View {
        let category = categories.first { $0.id == transaction.categoryID }
        let wallet = wallets.first { $0.id == transaction.walletID }
        Button {
            if editMode {
                withAnimation {
                    if let index = selectedTransactions.firstIndex(of: transaction) {
                        selectedTransactions.remove(at: index)
                    } else {
                        selectedTransactions.append(transaction)
                    }
                }
            } else {
                editTransaction = transaction
            }
        } label: {
            HStack {
                if editMode {
                    Group {
                        if selectedTransactions.contains(transaction) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.accentColor)
                        } else {
                            Image(systemName: "circle")
                                .foregroundStyle(.gray)
                        }
                    }
                    .font(.system(.title3, weight: .bold))
                }
                
                HStack(alignment: .top) {
                    if let category {
                        CategoryIconView(icon: category.icon, color: category.color)
                    } else {
                        CategoryIconView(icon: .creditcard)
                    }
                    VStack(alignment: .leading) {
                        HStack(alignment: .top) {
                            Text(category?.name ?? "no category")
                                .bold()
                            Spacer()
                            Text(transaction.displayAmount(code: wallet?.currency.shortCode ?? "$"))
                                .foregroundStyle(transaction.type == .income ? .green : .primary)
                        }
                        VStack(alignment: .leading) {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Image(systemName: "creditcard")
                                    .frame(width: 22)
                                Text(wallet?.name ?? "no wallet")
                            }
                            if !transaction.comment.isEmpty {
                                HStack(alignment: .firstTextBaseline, spacing: 3) {
                                    Image(systemName: "pencil.line")
                                        .frame(width: 22)
                                    Text(transaction.comment)
                                }
                            }
                        }
                        .foregroundStyle(.gray)
                    }
                }
            }
        }
        .foregroundStyle(.primary)
        .contextMenu {
            Button("edit", systemImage: "pencil") {
                editTransaction = transaction
            }
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(transaction)
            }
            .tint(.red)
            Divider()
            if selectedTransactions.contains(transaction) {
                Button("deselect", systemImage: "circle") {
                    withAnimation {
                        selectedTransactions.removeAll(where: { $0 == transaction })
                    }
                }
                .tint(.blue)
            } else {
                Button("select", systemImage: "checkmark.circle") {
                    withAnimation {
                        editMode = true
                        selectedTransactions.append(transaction)
                    }
                }
                .tint(.blue)
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            if selectedTransactions.contains(transaction) {
                Button("deselect", systemImage: "circle") {
                    withAnimation {
                        selectedTransactions.removeAll(where: { $0 == transaction })
                    }
                }
                .tint(.blue)
            } else {
                Button("select", systemImage: "checkmark.circle") {
                    withAnimation {
                        editMode = true
                        selectedTransactions.append(transaction)
                    }
                }
                .tint(.blue)
            }
            
            Button("edit", systemImage: "pencil") {
                editTransaction = transaction
            }
            .tint(.orange)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button("delete", systemImage: "trash", role: .destructive) {
                context.delete(model: transaction)
            }
            .tint(.red)
        }
    }
}

#Preview {
    TransactionsView()
        .modelContainer(for: models, inMemory: true)
}
