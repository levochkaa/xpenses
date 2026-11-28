// AppSync.swift

import ActivityKit
import SwiftUI
import WidgetKit

// MARK: - AppSync

/// Pushes the current totals to widgets and the Live Activity after every change.
@MainActor enum AppSync {
    private static var scheduled = false

    static var liveActivityEnabled: Bool {
        get { UserDefaults.shared.bool(forKey: "liveActivity.enabled") }
        set {
            UserDefaults.shared.set(newValue, forKey: "liveActivity.enabled")
            Task { newValue ? await startOrUpdateActivity() : await endActivities() }
        }
    }

    /// Refreshes once the current change is through: a save and the views it updates both ask, and each refresh
    /// fetches from the store, so asks in one turn of the main run loop make one refresh.
    static func refresh() {
        guard !scheduled else { return }
        scheduled = true
        Task { @MainActor in
            scheduled = false
            refreshNow()
        }
    }

    /// Only what the snapshot shows: this month, the last seven days and the five latest.
    static func snapshotLibrary(now: Date = .now) -> Library {
        let week = calendar.date(byAdding: .day, value: -7, to: calendar.startOfDay(for: now)) ?? now
        return Library.fetch(since: min(DateInterval.month(now).start, week))
    }

    static func makeSnapshot(_ library: Library, now: Date = .now) -> SpendingSnapshot {
        let today = library.transactions(in: .day(now))
        let month = library.transactions(in: .month(now))
        let general = library.general

        var byCategory = [Category.ID?: Double]()
        for transaction in month where transaction.type == .expense {
            byCategory[library.topID(transaction.categoryID), default: 0] += library.toGeneral(
                transaction.amount,
                wallet: library.wallet(transaction.walletID),
            ) ?? 0
        }
        let top = byCategory
            .sorted { $0.value > $1.value }
            .prefix(4)
            .map { id, amount in
                let category = library.category(id)
                return SpendingSnapshot.CategoryTotal(
                    name: category?.name.localized ?? String(localized: "No category"),
                    symbol: category.map { library.symbol(of: $0).filledImage } ?? "questionmark",
                    colorHex: category?.colorComponents.hex ?? 0x8E8E93,
                    amount: amount,
                )
            }

        let recent = library.transactions.prefix(5).map { transaction in
            let category = library.category(transaction.categoryID)
            return SpendingSnapshot.Item(
                id: transaction.id.uuidString,
                title: transaction.comment.isEmpty ? library.title(transaction) : transaction.comment,
                symbol: transaction.type == .transfer
                    ? "arrow.left.arrow.right"
                    : (category.map { library.symbol(of: $0).filledImage } ?? "questionmark"),
                colorHex: transaction.type == .transfer ? 0x5B4BFF : (category?.colorComponents.hex ?? 0x8E8E93),
                amount: library.signedGeneral(transaction),
                date: transaction.timestamp,
            )
        }

        let week = (0..<7).reversed().map { offset in
            let day = calendar.date(byAdding: .day, value: -offset, to: now) ?? now
            return library.spent(library.transactions(in: .day(day)))
        }

        return SpendingSnapshot(
            currencyCode: general.code,
            currencySymbol: general.symbol,
            day: calendar.startOfDay(for: now),
            todaySpent: library.spent(today),
            todayIncome: library.earned(today),
            todayCount: today.count,
            monthSpent: library.spent(month),
            monthIncome: library.earned(month),
            monthBudget: Budget.shared.monthly,
            totalBalance: library.totalBalance,
            topCategories: Array(top),
            recent: Array(recent),
            week: week,
        )
    }

    static func startOrUpdateActivity(snapshot: SpendingSnapshot? = nil) async {
        guard liveActivityEnabled, ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let snapshot = snapshot ?? makeSnapshot(snapshotLibrary())
        let state = contentState(snapshot)
        let endOfDay = DateInterval.day().end
        let content = ActivityContent(state: state, staleDate: endOfDay)

        let activities = Activity<TodayActivityAttributes>.activities
        if let activity = activities
            .first(where: { $0.attributes.currencyCode == snapshot.currencyCode && $0.activityState == .active })
        {
            await activity.update(content)
            for other in activities where other.id != activity.id {
                await other.end(nil, dismissalPolicy: .immediate)
            }
            return
        }
        for activity in activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        do {
            _ = try Activity.request(
                attributes: TodayActivityAttributes(
                    currencyCode: snapshot.currencyCode,
                    currencySymbol: snapshot.currencySymbol,
                ),
                content: content,
            )
        } catch {
            print("Live Activity: \(error)")
        }
    }

    static func endActivities() async {
        for activity in Activity<TodayActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private static func refreshNow() {
        let snapshot = makeSnapshot(snapshotLibrary())
        if !Persistence.isPreview {
            snapshot.save()
            WidgetCenter.shared.reloadAllTimelines()
            ControlCenter.shared.reloadAllControls()
        }
        Task { await startOrUpdateActivity(snapshot: snapshot) }
    }

    // MARK: - Live Activity

    private static func contentState(_ snapshot: SpendingSnapshot) -> TodayActivityAttributes.ContentState {
        let last = snapshot.recent.first(where: { calendar.isDateInToday($0.date) })
        return .init(
            spent: snapshot.spentToday,
            income: snapshot.isCurrentDay ? snapshot.todayIncome : 0,
            count: snapshot.isCurrentDay ? snapshot.todayCount : 0,
            lastTitle: last?.title,
            lastSymbol: last?.symbol,
            lastColorHex: last?.colorHex,
            lastAmount: last?.amount,
            dailyAllowance: Budget.shared.dailyAllowance(spentThisMonth: snapshot.monthSpent - snapshot.spentToday),
            monthSpent: snapshot.monthSpent,
            monthBudget: snapshot.monthBudget,
        )
    }
}

extension ColorComponents {
    var hex: Int {
        let r = Int((max(0, min(1, red)) * 255).rounded())
        let g = Int((max(0, min(1, green)) * 255).rounded())
        let b = Int((max(0, min(1, blue)) * 255).rounded())
        return (r << 16) | (g << 8) | b
    }
}
