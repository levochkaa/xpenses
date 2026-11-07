// Rates.swift

import Foundation
import Observation

/// Exchange rates from fawazahmed0/currency-api, cached in the App Group so the app works offline.
/// `table[base][code]` is how many units of `code` one unit of `base` buys.
@MainActor @Observable final class Rates {
    static let shared = Rates()

    private static let hosts = [
        "https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1",
        "https://latest.currency-api.pages.dev/v1",
    ]

    private(set) var table = [String: [String: Double]]()

    @ObservationIgnored private var fetchedAt = [String: Date]()
    @ObservationIgnored private var inFlight = Set<String>()

    private let defaults = UserDefaults.shared
    private let tableKey = "rates.table"
    private let datesKey = "rates.fetchedAt"

    private init() {
        if let data = defaults.data(forKey: tableKey),
           let table = try? JSONDecoder().decode([String: [String: Double]].self, from: data)
        {
            self.table = table
        }
        if let data = defaults.data(forKey: datesKey),
           let dates = try? JSONDecoder().decode([String: Date].self, from: data)
        {
            self.fetchedAt = dates
        }
    }

    func rates(base: String) -> [String: Double] {
        table[base.lowercased()] ?? [:]
    }

    /// Fetches rates for `base` when there are none or they are older than 6 hours.
    func refresh(base: String, force: Bool = false) async {
        let base = base.lowercased()
        if !force, let date = fetchedAt[base], date.timeIntervalSinceNow > -6 * 3600, table[base] != nil { return }
        guard !inFlight.contains(base) else { return }
        inFlight.insert(base)
        defer { inFlight.remove(base) }

        for host in Self.hosts {
            for suffix in [".min.json", ".json"] {
                guard let url = URL(string: "\(host)/currencies/\(base)\(suffix)") else { continue }
                do {
                    let (data, _) = try await URLSession.shared.data(from: url)
                    let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
                    guard let rates = object?[base] as? [String: Double], !rates.isEmpty else { continue }
                    table[base] = rates
                    fetchedAt[base] = .now
                    persist()
                    return
                } catch {
                    continue
                }
            }
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(table) { defaults.set(data, forKey: tableKey) }
        if let data = try? JSONEncoder().encode(fetchedAt) { defaults.set(data, forKey: datesKey) }
    }
}
