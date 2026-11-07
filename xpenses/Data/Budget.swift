// Budget.swift

import Foundation
import Observation

/// Monthly spending limit in the general currency. Kept in iCloud key-value storage, not in the
/// database, so the CloudKit schema stays as in 1.x.
@MainActor @Observable final class Budget {
    static let shared = Budget()

    private static let key = "budget.monthly"

    var monthly: Double? {
        didSet {
            guard !Persistence.isDemo else { return }
            if let monthly, monthly > 0 {
                cloud.set(monthly, forKey: Self.key)
                UserDefaults.shared.set(monthly, forKey: Self.key)
            } else {
                cloud.removeObject(forKey: Self.key)
                UserDefaults.shared.removeObject(forKey: Self.key)
            }
            cloud.synchronize()
        }
    }

    private let cloud = NSUbiquitousKeyValueStore.default

    private init() {
        if Persistence.isDemo {
            self.monthly = 2500 * (DemoData.scale[DemoData.general.id] ?? 1)
            return
        }
        cloud.synchronize()
        let value = cloud.object(forKey: Self.key) as? Double ?? UserDefaults.shared.object(forKey: Self.key) as? Double
        self.monthly = value
        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud,
            queue: .main,
        ) { _ in
            MainActor.assumeIsolated {
                let value = NSUbiquitousKeyValueStore.default.object(forKey: Budget.key) as? Double
                if Budget.shared.monthly != value { Budget.shared.monthly = value }
                AppSync.refresh()
            }
        }
    }

    /// What is left per day until the month ends, including today.
    func dailyAllowance(spentThisMonth: Double, date: Date = .now) -> Double? {
        guard let monthly else { return nil }
        let month = DateInterval.month(date)
        let daysLeft = max(
            calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: month.end).day ?? 1,
            1,
        )
        return max(monthly - spentThisMonth, 0) / Double(daysLeft)
    }
}
