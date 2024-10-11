// Store.swift

import SwiftUI
import StoreKit
import Observation

@Observable final class Store {
    static let shared = Store()
    
    var isSubscribed = false
    var initialized = false
    
    // @ObservationIgnored let groupID = getppid() != 0 ? "23B3B9E4" : "21548865"
    @ObservationIgnored let ids = [
        "com.levochkaa.xpenses.plus.year",
        "com.levochkaa.xpenses.plus.month",
    ]
    
    func update(_ status: Product.SubscriptionInfo.Status?) async {
        guard let status else { return }
        let isSubscribed = status.state.isSubscribed
        guard self.isSubscribed != isSubscribed else { return }
        await main { self.isSubscribed = isSubscribed }
    }
    
    func initialize() {
        updates()
        Task.background(priority: .high) {
            for await result in Transaction.currentEntitlements {
                guard case .verified(let transaction) = result else { continue }
                await self.update(transaction.subscriptionStatus)
            }
            await main { self.initialized = true }
        }
//        fetch()
    }
    
//    func fetch() {
//        Task.background(priority: .high) { [self] in
//            defer {
//                Task.main(delay: 5) {
//                    self.fetch()
//                }
//            }
//            await update()
//            await finishTransactionsIfNeeded()
//        }
//    }
    
//    func update(_ subscriptionStatus: Product.SubscriptionInfo.Status? = nil) async {
//        do {
//            let status = try await Product.SubscriptionInfo.status(for: groupID)
//                .sorted { $0.state.isSubscribed && !$1.state.isSubscribed }
//                .first
//            guard let status else { return }
//            let isSubscribed = status.state.isSubscribed
//            guard self.isSubscribed != isSubscribed else { return }
//            await MainActor.run {
//                self.isSubscribed = isSubscribed
//            }
//        } catch {
//            print("error fetching status: \(error)")
//        }
//    }
    
//    func verify<T>(_ verificationResult: VerificationResult<T>) -> T? {
//        switch verificationResult {
//        case let .verified(signedType):
//            return signedType
//        case let .unverified(_, verificationError):
//            print("error verifying result: \(verificationError)")
//            return nil
//        }
//    }
    
//    private func finishTransactionsIfNeeded() async {
//        // guard isSubscribed else { return }
//        for await result in Transaction.unfinished {
//            await verify(result)?.finish()
//        }
//    }
    
    private func updates() {
        Task.background(priority: .background) {
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await transaction.finish()
                await self.update(transaction.subscriptionStatus)
            }
        }
    }
}

extension Product.SubscriptionInfo.RenewalState {
    var isSubscribed: Bool {
        self == .subscribed || self == .inGracePeriod
    }
}
