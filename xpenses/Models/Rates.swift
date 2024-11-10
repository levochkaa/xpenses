// Rates.swift

import Foundation
import Observation

@Observable final class Rates {
    static let shared = Rates()
    
    var initialized = false
    var generalCurrency: DynamicCurrency = .usd
    var generalCurrencyCode: String { generalCurrency.currencyCode.lowercased() }
    /// currencyCode: Currency Name
    var currencies = [String: String]()
    var rates: [String: [String: Double]] = [:]
    /// currencyCode: rate
    var currentRates: [String: Double] { rates[generalCurrency.currencyCode.lowercased()] ?? [:] }
    
    private let session: URLSession = .shared
    private var hostURL: String { "https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1" }
    private var fallbackHostURL: String { "https://latest.currency-api.pages.dev/v1" }
    private var urls: [HostURL] { [
        .init(host: hostURL, min: true),
        .init(host: fallbackHostURL, min: true),
        .init(host: hostURL, min: false),
        .init(host: fallbackHostURL, min: false),
    ] }
    
    private func fetchCurrencies() async {
        for url in urls {
            do {
                let (data, _) = try await session.data(from: url.currencies)
                currencies = try JSONSerialization.jsonObject(with: data, options: []) as? [String: String] ?? [:]
                break
            } catch {
                continue
            }
        }
    }
    
    private func fetchCurrency(currencyCode: String) async {
        for url in urls {
            do {
                let (data, _) = try await session.data(from: url.currency(currencyCode: currencyCode))
                let currency = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] ?? [:]
                await MainActor.run {
                    rates[currencyCode] = currency[currencyCode] as? [String: Double] ?? [:]
                }
                break
            } catch {
                continue
            }
        }
    }
    
    @MainActor func initialize(using generalCurrency: DynamicCurrency) {
        self.generalCurrency = generalCurrency
        fetch()
    }
    
    func fetchGeneralCurrencyIfNeeded() async {
        guard rates[generalCurrencyCode] == nil else { return }
        await fetchCurrency(currencyCode: generalCurrencyCode)
    }
    
    private func fetch() {
        Task.main(priority: .high) {
            await self.fetchCurrencies()
            await self.fetchCurrency(currencyCode: self.generalCurrencyCode)
            await main { self.initialized = true }
        }
    }
}

struct HostURL {
    let host: String
    let min: Bool
    
    var currencies: URL { URL(string: "\(host)/currencies\(min ? ".min" : "").json")! }
    func currency(currencyCode: String) -> URL {
        URL(string: "\(host)/currencies/\(currencyCode)\(min ? ".min" : "").json")!
    }
}
