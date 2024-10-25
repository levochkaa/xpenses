// Rates.swift

import Foundation
import Observation

@Observable final class Rates {
    static let shared = Rates()
    
    /// currencyCode: Currency Name
    var currencies = [String: String]()
    // var rates: [String: [String: Double]] = [:]
    /// currencyCode: rate
    var usdRates: [String: Double] = [:] // { rates["usd"] ?? [:] }
    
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
                usdRates = currency[currencyCode] as? [String: Double] ?? [:]
                break
            } catch {
                continue
            }
        }
    }
    
    func initialize() {
        fetch()
    }
    
    func fetch() {
        Task {
            await fetchCurrencies()
            await fetchCurrency(currencyCode: "usd")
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
