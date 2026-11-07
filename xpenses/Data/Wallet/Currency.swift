// Currency.swift

import SwiftData
import SwiftUI

// MARK: - Currency

enum Currency: String, Codable {
    case usd, rub, `try`, gel, kgs, eur, czk
}

// MARK: - DynamicCurrency

@Model final class DynamicCurrency: Identifiable, DataModel {
    static var _1000sats: DynamicCurrency { .init(
        "1000sats",
        name: "1000 Sats",
        currencyCode: "1000SATS",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var bgn: DynamicCurrency { .init(
        "bgn",
        name: "Bulgarian Lev",
        currencyCode: "BGN",
        symbol: "лв",
        abbreviation: nil,
    ) }
    static var veb: DynamicCurrency { .init(
        "veb",
        name: "Venezuelan Bolívar",
        currencyCode: "VEB",
        symbol: "Bs",
        abbreviation: nil,
    ) }
    static var ats: DynamicCurrency { .init(
        "ats",
        name: "Austrian Schilling",
        currencyCode: "ATS",
        symbol: "öS",
        abbreviation: nil,
    ) }
    static var mtl: DynamicCurrency { .init(
        "mtl",
        name: "Maltese Lira",
        currencyCode: "MTL",
        symbol: "₤",
        abbreviation: nil,
    ) }
    static var near: DynamicCurrency { .init(
        "near",
        name: "NEAR Protocol",
        currencyCode: "NEAR",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var hrk: DynamicCurrency { .init(
        "hrk",
        name: "Croatian Kuna",
        currencyCode: "HRK",
        symbol: "kn",
        abbreviation: nil,
    ) }
    static var mmk: DynamicCurrency { .init(
        "mmk",
        name: "Burmese Kyat",
        currencyCode: "MMK",
        symbol: "K",
        abbreviation: nil,
    ) }
    static var jmd: DynamicCurrency { .init(
        "jmd",
        name: "Jamaican Dollar",
        currencyCode: "JMD",
        symbol: "J$",
        abbreviation: nil,
    ) }
    static var dot: DynamicCurrency {
        .init("dot", name: "Polkadot", currencyCode: "DOT", symbol: "•", abbreviation: nil)
    }

    static var shib: DynamicCurrency { .init(
        "shib",
        name: "Shiba Inu",
        currencyCode: "SHIB",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var cspr: DynamicCurrency { .init(
        "cspr",
        name: "Casper",
        currencyCode: "CSPR",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var eur: DynamicCurrency { .init("eur", name: "Euro", currencyCode: "EUR", symbol: "€", abbreviation: nil) }
    static var ltc: DynamicCurrency {
        .init("ltc", name: "Litecoin", currencyCode: "LTC", symbol: "Ł", abbreviation: nil)
    }

    static var paxg: DynamicCurrency { .init(
        "paxg",
        name: "PAX Gold",
        currencyCode: "PAXG",
        symbol: "XAU",
        abbreviation: nil,
    ) }
    static var cve: DynamicCurrency { .init(
        "cve",
        name: "Cape Verdean Escudo",
        currencyCode: "CVE",
        symbol: "Esc",
        abbreviation: nil,
    ) }
    static var mru: DynamicCurrency { .init(
        "mru",
        name: "Mauritanian Ouguiya",
        currencyCode: "MRU",
        symbol: "UM",
        abbreviation: nil,
    ) }
    static var mro: DynamicCurrency { .init(
        "mro",
        name: "Mauritanian Ouguiya",
        currencyCode: "MRO",
        symbol: "UM",
        abbreviation: nil,
    ) }
    static var usd: DynamicCurrency { .init(
        "usd",
        name: "US Dollar",
        currencyCode: "USD",
        symbol: "$",
        abbreviation: nil,
        isGeneral: true,
    ) }
    static var djf: DynamicCurrency { .init(
        "djf",
        name: "Djiboutian Franc",
        currencyCode: "DJF",
        symbol: "Fdj",
        abbreviation: nil,
    ) }
    static var zec: DynamicCurrency { .init("zec", name: "ZCash", currencyCode: "ZEC", symbol: "Z", abbreviation: nil) }
    static var bat: DynamicCurrency { .init(
        "bat",
        name: "Basic Attention Token",
        currencyCode: "BAT",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var fil: DynamicCurrency {
        .init("fil", name: "Filecoin", currencyCode: "FIL", symbol: "₣", abbreviation: nil)
    }

    static var jep: DynamicCurrency { .init(
        "jep",
        name: "Jersey Pound",
        currencyCode: "JEP",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var imp: DynamicCurrency { .init(
        "imp",
        name: "Isle of Man Pound",
        currencyCode: "IMP",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var gusd: DynamicCurrency { .init(
        "gusd",
        name: "Gemini US Dollar",
        currencyCode: "GUSD",
        symbol: "$",
        abbreviation: "$GUSD",
    ) }
    static var kyd: DynamicCurrency { .init(
        "kyd",
        name: "Caymanian Dollar",
        currencyCode: "KYD",
        symbol: "CI$",
        abbreviation: nil,
    ) }
    static var dfi: DynamicCurrency { .init(
        "dfi",
        name: "DfiStarter",
        currencyCode: "DFI",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var hbar: DynamicCurrency { .init(
        "hbar",
        name: "Hedera",
        currencyCode: "HBAR",
        symbol: "₮",
        abbreviation: nil,
    ) }
    static var mkr: DynamicCurrency { .init("mkr", name: "Maker", currencyCode: "MKR", symbol: nil, abbreviation: nil) }
    static var srd: DynamicCurrency { .init(
        "srd",
        name: "Surinamese Dollar",
        currencyCode: "SRD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var agix: DynamicCurrency { .init(
        "agix",
        name: "SingularityNET",
        currencyCode: "AGIX",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var pln: DynamicCurrency { .init(
        "pln",
        name: "Polish Zloty",
        currencyCode: "PLN",
        symbol: "zł",
        abbreviation: nil,
    ) }
    static var ape: DynamicCurrency {
        .init("ape", name: "ApeCoin", currencyCode: "APE", symbol: nil, abbreviation: nil)
    }

    static var thb: DynamicCurrency { .init(
        "thb",
        name: "Thai Baht",
        currencyCode: "THB",
        symbol: "฿",
        abbreviation: nil,
    ) }
    static var dydx: DynamicCurrency {
        .init("dydx", name: "dYdX", currencyCode: "DYDX", symbol: nil, abbreviation: nil)
    }

    static var fxs: DynamicCurrency { .init(
        "fxs",
        name: "Frax Share",
        currencyCode: "FXS",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var ltl: DynamicCurrency { .init(
        "ltl",
        name: "Lithuanian Litas",
        currencyCode: "LTL",
        symbol: "Lt",
        abbreviation: nil,
    ) }
    static var zwg: DynamicCurrency { .init(
        "zwg",
        name: "Zimbabwean Dollar Gold",
        currencyCode: "ZWG",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var egp: DynamicCurrency { .init(
        "egp",
        name: "Egyptian Pound",
        currencyCode: "EGP",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var gno: DynamicCurrency { .init("gno", name: "Gnosis", currencyCode: "GNO", symbol: nil, abbreviation: nil)
    }

    static var bsw: DynamicCurrency { .init("bsw", name: "Biswap", currencyCode: "BSW", symbol: nil, abbreviation: nil)
    }

    static var crv: DynamicCurrency { .init(
        "crv",
        name: "Curve DAO Token",
        currencyCode: "CRV",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var pepe: DynamicCurrency {
        .init("pepe", name: "Pepe", currencyCode: "PEPE", symbol: nil, abbreviation: nil)
    }

    static var ton: DynamicCurrency { .init(
        "ton",
        name: "Tokamak Network",
        currencyCode: "TON",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var vuv: DynamicCurrency { .init(
        "vuv",
        name: "Ni-Vanuatu Vatu",
        currencyCode: "VUV",
        symbol: "Vt",
        abbreviation: nil,
    ) }
    static var bnb: DynamicCurrency { .init(
        "bnb",
        name: "Binance Coin",
        currencyCode: "BNB",
        symbol: "₿",
        abbreviation: nil,
    ) }
    static var xcd: DynamicCurrency { .init(
        "xcd",
        name: "East Caribbean Dollar",
        currencyCode: "XCD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var stn: DynamicCurrency { .init(
        "stn",
        name: "Sao Tomean Dobra",
        currencyCode: "STN",
        symbol: "Db",
        abbreviation: nil,
    ) }
    static var inch: DynamicCurrency { .init(
        "1inch",
        name: "1inch",
        currencyCode: "1INCH",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var jpy: DynamicCurrency { .init(
        "jpy",
        name: "Japanese Yen",
        currencyCode: "JPY",
        symbol: "¥",
        abbreviation: nil,
    ) }
    static var sbd: DynamicCurrency { .init(
        "sbd",
        name: "Solomon Islander Dollar",
        currencyCode: "SBD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var theta: DynamicCurrency { .init(
        "theta",
        name: "Theta",
        currencyCode: "THETA",
        symbol: "Θ",
        abbreviation: nil,
    ) }
    static var grd: DynamicCurrency { .init(
        "grd",
        name: "Greek Drachma",
        currencyCode: "GRD",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var clp: DynamicCurrency { .init(
        "clp",
        name: "Chilean Peso",
        currencyCode: "CLP",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var qtum: DynamicCurrency {
        .init("qtum", name: "QTUM", currencyCode: "QTUM", symbol: "Q", abbreviation: nil)
    }

    static var uni: DynamicCurrency {
        .init("uni", name: "Uniswap", currencyCode: "UNI", symbol: nil, abbreviation: nil)
    }

    static var zmw: DynamicCurrency { .init(
        "zmw",
        name: "Zambian Kwacha",
        currencyCode: "ZMW",
        symbol: "ZK",
        abbreviation: nil,
    ) }
    static var gtq: DynamicCurrency { .init(
        "gtq",
        name: "Guatemalan Quetzal",
        currencyCode: "GTQ",
        symbol: "Q",
        abbreviation: nil,
    ) }
    static var syp: DynamicCurrency { .init(
        "syp",
        name: "Syrian Pound",
        currencyCode: "SYP",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var frax: DynamicCurrency {
        .init("frax", name: "Frax", currencyCode: "FRAX", symbol: nil, abbreviation: nil)
    }

    static var gmx: DynamicCurrency { .init(
        "gmx",
        name: "Goldmaxcoin",
        currencyCode: "GMX",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var bnd: DynamicCurrency { .init(
        "bnd",
        name: "Bruneian Dollar",
        currencyCode: "BND",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var `try`: DynamicCurrency { .init(
        "try",
        name: "Turkish Lira",
        currencyCode: "TRY",
        symbol: "₺",
        abbreviation: nil,
    ) }
    static var gt: DynamicCurrency { .init("gt", name: "GateToken", currencyCode: "GT", symbol: nil, abbreviation: nil)
    }

    static var knc: DynamicCurrency { .init(
        "knc",
        name: "Kyber Network Crystals",
        currencyCode: "KNC",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var xch: DynamicCurrency { .init("xch", name: "Chia", currencyCode: "XCH", symbol: "Ξ", abbreviation: nil) }
    static var lsl: DynamicCurrency { .init(
        "lsl",
        name: "Basotho Loti",
        currencyCode: "LSL",
        symbol: "L",
        abbreviation: nil,
    ) }
    static var sgd: DynamicCurrency { .init(
        "sgd",
        name: "Singapore Dollar",
        currencyCode: "SGD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var tusd: DynamicCurrency { .init(
        "tusd",
        name: "True USD",
        currencyCode: "TUSD",
        symbol: "$",
        abbreviation: "$TUSD",
    ) }
    static var btn: DynamicCurrency { .init(
        "btn",
        name: "Bhutanese Ngultrum",
        currencyCode: "BTN",
        symbol: "Nu.",
        abbreviation: nil,
    ) }
    static var mop: DynamicCurrency { .init(
        "mop",
        name: "Macau Pataca",
        currencyCode: "MOP",
        symbol: "P",
        abbreviation: nil,
    ) }
    static var cnh: DynamicCurrency { .init(
        "cnh",
        name: "Chinese Yuan Renminbi Offshore",
        currencyCode: "CNH",
        symbol: "¥",
        abbreviation: nil,
    ) }
    static var bam: DynamicCurrency { .init(
        "bam",
        name: "Bosnian Convertible Mark",
        currencyCode: "BAM",
        symbol: "KM",
        abbreviation: nil,
    ) }
    static var kpw: DynamicCurrency { .init(
        "kpw",
        name: "North Korean Won",
        currencyCode: "KPW",
        symbol: "₩",
        abbreviation: nil,
    ) }
    static var xlm: DynamicCurrency { .init(
        "xlm",
        name: "Stellar Lumen",
        currencyCode: "XLM",
        symbol: "✦",
        abbreviation: nil,
    ) }
    static var omr: DynamicCurrency { .init(
        "omr",
        name: "Omani Rial",
        currencyCode: "OMR",
        symbol: "﷼",
        abbreviation: nil,
    ) }
    static var kda: DynamicCurrency { .init("kda", name: "Kadena", currencyCode: "KDA", symbol: nil, abbreviation: nil)
    }

    static var pkr: DynamicCurrency { .init(
        "pkr",
        name: "Pakistani Rupee",
        currencyCode: "PKR",
        symbol: "₨",
        abbreviation: nil,
    ) }
    static var aoa: DynamicCurrency { .init(
        "aoa",
        name: "Angolan Kwanza",
        currencyCode: "AOA",
        symbol: "Kz",
        abbreviation: nil,
    ) }
    static var zar: DynamicCurrency { .init(
        "zar",
        name: "South African Rand",
        currencyCode: "ZAR",
        symbol: "R",
        abbreviation: nil,
    ) }
    static var mana: DynamicCurrency { .init(
        "mana",
        name: "Mana Coin Decentraland",
        currencyCode: "MANA",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var gnf: DynamicCurrency { .init(
        "gnf",
        name: "Guinean Franc",
        currencyCode: "GNF",
        symbol: "FG",
        abbreviation: nil,
    ) }
    static var krw: DynamicCurrency { .init(
        "krw",
        name: "South Korean Won",
        currencyCode: "KRW",
        symbol: "₩",
        abbreviation: nil,
    ) }
    static var sek: DynamicCurrency { .init(
        "sek",
        name: "Swedish Krona",
        currencyCode: "SEK",
        symbol: "kr",
        abbreviation: nil,
    ) }
    static var hot: DynamicCurrency { .init(
        "hot",
        name: "Hydro Protocol",
        currencyCode: "HOT",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var vnd: DynamicCurrency { .init(
        "vnd",
        name: "Vietnamese Dong",
        currencyCode: "VND",
        symbol: "₫",
        abbreviation: nil,
    ) }
    static var szl: DynamicCurrency { .init(
        "szl",
        name: "Swazi Lilangeni",
        currencyCode: "SZL",
        symbol: "E",
        abbreviation: nil,
    ) }
    static var rub: DynamicCurrency { .init(
        "rub",
        name: "Russian Ruble",
        currencyCode: "RUB",
        symbol: "₽",
        abbreviation: nil,
    ) }
    static var avax: DynamicCurrency { .init(
        "avax",
        name: "Avalanche",
        currencyCode: "AVAX",
        symbol: "₳",
        abbreviation: nil,
    ) }
    static var ftt: DynamicCurrency { .init(
        "ftt",
        name: "FarmaTrust",
        currencyCode: "FTT",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var aed: DynamicCurrency { .init(
        "aed",
        name: "Emirati Dirham",
        currencyCode: "AED",
        symbol: "د.إ",
        abbreviation: nil,
    ) }
    static var ggp: DynamicCurrency { .init(
        "ggp",
        name: "Guernsey Pound",
        currencyCode: "GGP",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var sand: DynamicCurrency { .init(
        "sand",
        name: "The Sandbox",
        currencyCode: "SAND",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var mur: DynamicCurrency { .init(
        "mur",
        name: "Mauritian Rupee",
        currencyCode: "MUR",
        symbol: "₨",
        abbreviation: nil,
    ) }
    static var mad: DynamicCurrency { .init(
        "mad",
        name: "Moroccan Dirham",
        currencyCode: "MAD",
        symbol: "د.م.",
        abbreviation: nil,
    ) }
    static var arb: DynamicCurrency {
        .init("arb", name: "Arbitrum", currencyCode: "ARB", symbol: nil, abbreviation: nil)
    }

    static var xag: DynamicCurrency { .init(
        "xag",
        name: "Silver Ounce",
        currencyCode: "XAG",
        symbol: "oz",
        abbreviation: nil,
    ) }
    static var ttd: DynamicCurrency { .init(
        "ttd",
        name: "Trinidadian Dollar",
        currencyCode: "TTD",
        symbol: "TT$",
        abbreviation: nil,
    ) }
    static var tmm: DynamicCurrency { .init(
        "tmm",
        name: "Turkmenistani Manat",
        currencyCode: "TMM",
        symbol: "m",
        abbreviation: nil,
    ) }
    static var xbt: DynamicCurrency {
        .init("xbt", name: "Bitcoin", currencyCode: "XBT", symbol: "₿", abbreviation: nil)
    }

    static var sdd: DynamicCurrency { .init(
        "sdd",
        name: "Sudanese Dinar",
        currencyCode: "SDD",
        symbol: "LSd",
        abbreviation: nil,
    ) }
    static var iqd: DynamicCurrency { .init(
        "iqd",
        name: "Iraqi Dinar",
        currencyCode: "IQD",
        symbol: "ع.د",
        abbreviation: nil,
    ) }
    static var usdt: DynamicCurrency { .init(
        "usdt",
        name: "Tether",
        currencyCode: "USDT",
        symbol: "$",
        abbreviation: "$USDT",
    ) }
    static var pgk: DynamicCurrency { .init(
        "pgk",
        name: "Papua New Guinean Kina",
        currencyCode: "PGK",
        symbol: "K",
        abbreviation: nil,
    ) }
    static var dash: DynamicCurrency { .init(
        "dash",
        name: "Digital Cash",
        currencyCode: "DASH",
        symbol: "Đ",
        abbreviation: nil,
    ) }
    static var mnt: DynamicCurrency { .init(
        "mnt",
        name: "Mongolian Tughrik",
        currencyCode: "MNT",
        symbol: "₮",
        abbreviation: nil,
    ) }
    static var khr: DynamicCurrency { .init(
        "khr",
        name: "Cambodian Riel",
        currencyCode: "KHR",
        symbol: "៛",
        abbreviation: nil,
    ) }
    static var nexo: DynamicCurrency {
        .init("nexo", name: "NEXO", currencyCode: "NEXO", symbol: nil, abbreviation: nil)
    }

    static var bmd: DynamicCurrency { .init(
        "bmd",
        name: "Bermudian Dollar",
        currencyCode: "BMD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var aud: DynamicCurrency { .init(
        "aud",
        name: "Australian Dollar",
        currencyCode: "AUD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var uzs: DynamicCurrency { .init(
        "uzs",
        name: "Uzbekistani Som",
        currencyCode: "UZS",
        symbol: "₸",
        abbreviation: nil,
    ) }
    static var etb: DynamicCurrency { .init(
        "etb",
        name: "Ethiopian Birr",
        currencyCode: "ETB",
        symbol: "Br",
        abbreviation: nil,
    ) }
    static var itl: DynamicCurrency { .init(
        "itl",
        name: "Italian Lira",
        currencyCode: "ITL",
        symbol: "₤",
        abbreviation: nil,
    ) }
    static var comp: DynamicCurrency { .init(
        "comp",
        name: "Compound",
        currencyCode: "COMP",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var lvl: DynamicCurrency { .init(
        "lvl",
        name: "Latvian Lat",
        currencyCode: "LVL",
        symbol: "Ls",
        abbreviation: nil,
    ) }
    static var tjs: DynamicCurrency { .init(
        "tjs",
        name: "Tajikistani Somoni",
        currencyCode: "TJS",
        symbol: "ЅМ",
        abbreviation: nil,
    ) }
    static var snx: DynamicCurrency { .init(
        "snx",
        name: "Synthetix Network",
        currencyCode: "SNX",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var zmk: DynamicCurrency { .init(
        "zmk",
        name: "Zambian Kwacha",
        currencyCode: "ZMK",
        symbol: "ZK",
        abbreviation: nil,
    ) }
    static var icp: DynamicCurrency { .init(
        "icp",
        name: "Internet Computer",
        currencyCode: "ICP",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var cro: DynamicCurrency { .init(
        "cro",
        name: "Crypto.com Chain",
        currencyCode: "CRO",
        symbol: "₳",
        abbreviation: nil,
    ) }
    static var busd: DynamicCurrency { .init(
        "busd",
        name: "Binance USD",
        currencyCode: "BUSD",
        symbol: "$",
        abbreviation: "$BUSD",
    ) }
    static var cyp: DynamicCurrency { .init(
        "cyp",
        name: "Cypriot Pound",
        currencyCode: "CYP",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var eth: DynamicCurrency {
        .init("eth", name: "Ethereum", currencyCode: "ETH", symbol: "Ξ", abbreviation: nil)
    }

    static var uyu: DynamicCurrency { .init(
        "uyu",
        name: "Uruguayan Peso",
        currencyCode: "UYU",
        symbol: "$U",
        abbreviation: nil,
    ) }
    static var usdc: DynamicCurrency { .init(
        "usdc",
        name: "USDC",
        currencyCode: "USDC",
        symbol: "$",
        abbreviation: "$USDC",
    ) }
    static var xrp: DynamicCurrency { .init("xrp", name: "Ripple", currencyCode: "XRP", symbol: "Ʀ", abbreviation: nil)
    }

    static var dkk: DynamicCurrency { .init(
        "dkk",
        name: "Danish Krone",
        currencyCode: "DKK",
        symbol: "kr",
        abbreviation: nil,
    ) }
    static var bzd: DynamicCurrency { .init(
        "bzd",
        name: "Belizean Dollar",
        currencyCode: "BZD",
        symbol: "BZ$",
        abbreviation: nil,
    ) }
    static var cuc: DynamicCurrency { .init(
        "cuc",
        name: "Cuban Convertible Peso",
        currencyCode: "CUC",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var pen: DynamicCurrency { .init(
        "pen",
        name: "Peruvian Sol",
        currencyCode: "PEN",
        symbol: "S/.",
        abbreviation: nil,
    ) }
    static var dzd: DynamicCurrency { .init(
        "dzd",
        name: "Algerian Dinar",
        currencyCode: "DZD",
        symbol: "د.ج",
        abbreviation: nil,
    ) }
    static var kava: DynamicCurrency {
        .init("kava", name: "Kava", currencyCode: "KAVA", symbol: nil, abbreviation: nil)
    }

    static var qar: DynamicCurrency { .init(
        "qar",
        name: "Qatari Riyal",
        currencyCode: "QAR",
        symbol: "﷼",
        abbreviation: nil,
    ) }
    static var rune: DynamicCurrency { .init(
        "rune",
        name: "THORChain (ERC20)",
        currencyCode: "RUNE",
        symbol: "Rune",
        abbreviation: nil,
    ) }
    static var apt: DynamicCurrency { .init("apt", name: "Aptos", currencyCode: "APT", symbol: nil, abbreviation: nil) }
    static var afn: DynamicCurrency { .init(
        "afn",
        name: "Afghan Afghani",
        currencyCode: "AFN",
        symbol: "؋",
        abbreviation: nil,
    ) }
    static var xau: DynamicCurrency { .init(
        "xau",
        name: "Gold Ounce",
        currencyCode: "XAU",
        symbol: "oz",
        abbreviation: nil,
    ) }
    static var eos: DynamicCurrency { .init("eos", name: "EOS", currencyCode: "EOS", symbol: "Ξ", abbreviation: nil) }
    static var mxn: DynamicCurrency { .init(
        "mxn",
        name: "Mexican Peso",
        currencyCode: "MXN",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var lrc: DynamicCurrency {
        .init("lrc", name: "Loopring", currencyCode: "LRC", symbol: nil, abbreviation: nil)
    }

    static var btt: DynamicCurrency { .init(
        "btt",
        name: "BitTorrent",
        currencyCode: "BTT",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var bbd: DynamicCurrency { .init(
        "bbd",
        name: "Barbadian or Bajan Dollar",
        currencyCode: "BBD",
        symbol: "Bds$",
        abbreviation: nil,
    ) }
    static var sar: DynamicCurrency { .init(
        "sar",
        name: "Saudi Arabian Riyal",
        currencyCode: "SAR",
        symbol: "﷼",
        abbreviation: nil,
    ) }
    static var rsd: DynamicCurrency { .init(
        "rsd",
        name: "Serbian Dinar",
        currencyCode: "RSD",
        symbol: "din.",
        abbreviation: nil,
    ) }
    static var cvx: DynamicCurrency { .init(
        "cvx",
        name: "Convex Finance",
        currencyCode: "CVX",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var kzt: DynamicCurrency { .init(
        "kzt",
        name: "Kazakhstani Tenge",
        currencyCode: "KZT",
        symbol: "₸",
        abbreviation: nil,
    ) }
    static var bef: DynamicCurrency { .init(
        "bef",
        name: "Belgian Franc",
        currencyCode: "BEF",
        symbol: "FR",
        abbreviation: nil,
    ) }
    static var mzm: DynamicCurrency { .init(
        "mzm",
        name: "Mozambican Metical",
        currencyCode: "MZM",
        symbol: "MT",
        abbreviation: nil,
    ) }
    static var bdt: DynamicCurrency { .init(
        "bdt",
        name: "Bangladeshi Taka",
        currencyCode: "BDT",
        symbol: "৳",
        abbreviation: nil,
    ) }
    static var azm: DynamicCurrency { .init(
        "azm",
        name: "Azerbaijani Manat",
        currencyCode: "AZM",
        symbol: "m",
        abbreviation: nil,
    ) }
    static var xpt: DynamicCurrency { .init(
        "xpt",
        name: "Platinum Ounce",
        currencyCode: "XPT",
        symbol: "oz",
        abbreviation: nil,
    ) }
    static var trx: DynamicCurrency { .init("trx", name: "TRON", currencyCode: "TRX", symbol: "₮", abbreviation: nil) }
    static var pyg: DynamicCurrency { .init(
        "pyg",
        name: "Paraguayan Guarani",
        currencyCode: "PYG",
        symbol: "₲",
        abbreviation: nil,
    ) }
    static var irr: DynamicCurrency { .init(
        "irr",
        name: "Iranian Rial",
        currencyCode: "IRR",
        symbol: "﷼",
        abbreviation: nil,
    ) }
    static var cop: DynamicCurrency { .init(
        "cop",
        name: "Colombian Peso",
        currencyCode: "COP",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var grt: DynamicCurrency { .init(
        "grt",
        name: "The Graph",
        currencyCode: "GRT",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var dem: DynamicCurrency { .init(
        "dem",
        name: "German Deutsche Mark",
        currencyCode: "DEM",
        symbol: "DM",
        abbreviation: nil,
    ) }
    static var chz: DynamicCurrency { .init("chz", name: "Chiliz", currencyCode: "CHZ", symbol: nil, abbreviation: nil)
    }

    static var imx: DynamicCurrency { .init(
        "imx",
        name: "Immutable X",
        currencyCode: "IMX",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var gbp: DynamicCurrency { .init(
        "gbp",
        name: "British Pound",
        currencyCode: "GBP",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var ves: DynamicCurrency { .init(
        "ves",
        name: "Venezuelan Bolívar",
        currencyCode: "VES",
        symbol: "Bs.S",
        abbreviation: nil,
    ) }
    static var gyd: DynamicCurrency { .init(
        "gyd",
        name: "Guyanese Dollar",
        currencyCode: "GYD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var scr: DynamicCurrency { .init(
        "scr",
        name: "Seychellois Rupee",
        currencyCode: "SCR",
        symbol: "₨",
        abbreviation: nil,
    ) }
    static var celo: DynamicCurrency {
        .init("celo", name: "Celo", currencyCode: "CELO", symbol: nil, abbreviation: nil)
    }

    static var spl: DynamicCurrency { .init(
        "spl",
        name: "Seborgan Luigino",
        currencyCode: "SPL",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var ern: DynamicCurrency { .init(
        "ern",
        name: "Eritrean Nakfa",
        currencyCode: "ERN",
        symbol: "Nkf",
        abbreviation: nil,
    ) }
    static var mvr: DynamicCurrency { .init(
        "mvr",
        name: "Maldivian Rufiyaa",
        currencyCode: "MVR",
        symbol: "ރ",
        abbreviation: nil,
    ) }
    static var ils: DynamicCurrency { .init(
        "ils",
        name: "Israeli Shekel",
        currencyCode: "ILS",
        symbol: "₪",
        abbreviation: nil,
    ) }
    static var npr: DynamicCurrency { .init(
        "npr",
        name: "Nepalese Rupee",
        currencyCode: "NPR",
        symbol: "₨",
        abbreviation: nil,
    ) }
    static var cny: DynamicCurrency { .init(
        "cny",
        name: "Chinese Yuan Renminbi",
        currencyCode: "CNY",
        symbol: "¥",
        abbreviation: nil,
    ) }
    static var rwf: DynamicCurrency { .init(
        "rwf",
        name: "Rwandan Franc",
        currencyCode: "RWF",
        symbol: "FRw",
        abbreviation: nil,
    ) }
    static var cup: DynamicCurrency { .init(
        "cup",
        name: "Cuban Peso",
        currencyCode: "CUP",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var pte: DynamicCurrency { .init(
        "pte",
        name: "Portuguese Escudo",
        currencyCode: "PTE",
        symbol: "Esc",
        abbreviation: nil,
    ) }
    static var ar: DynamicCurrency { .init("ar", name: "Arweave", currencyCode: "AR", symbol: nil, abbreviation: nil) }
    static var op: DynamicCurrency { .init("op", name: "Optimism", currencyCode: "OP", symbol: nil, abbreviation: nil) }
    static var dcr: DynamicCurrency { .init("dcr", name: "Decred", currencyCode: "DCR", symbol: "Ð", abbreviation: nil)
    }

    static var inj: DynamicCurrency { .init(
        "inj",
        name: "Injective",
        currencyCode: "INJ",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var stx: DynamicCurrency { .init(
        "stx",
        name: "Stacks",
        currencyCode: "STX",
        symbol: "Stacks",
        abbreviation: nil,
    ) }
    static var mxv: DynamicCurrency { .init("mxv", name: "MXV", currencyCode: "MXV", symbol: nil, abbreviation: nil) }
    static var dop: DynamicCurrency { .init(
        "dop",
        name: "Dominican Peso",
        currencyCode: "DOP",
        symbol: "RD$",
        abbreviation: nil,
    ) }
    static var rvn: DynamicCurrency { .init(
        "rvn",
        name: "Ravencoin",
        currencyCode: "RVN",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var sui: DynamicCurrency { .init("sui", name: "Sui", currencyCode: "SUI", symbol: nil, abbreviation: nil) }
    static var kwd: DynamicCurrency { .init(
        "kwd",
        name: "Kuwaiti Dinar",
        currencyCode: "KWD",
        symbol: "د.ك",
        abbreviation: nil,
    ) }
    static var neo: DynamicCurrency { .init("neo", name: "NEO", currencyCode: "NEO", symbol: "Ξ", abbreviation: nil) }
    static var mwk: DynamicCurrency { .init(
        "mwk",
        name: "Malawian Kwacha",
        currencyCode: "MWK",
        symbol: "MK",
        abbreviation: nil,
    ) }
    static var qnt: DynamicCurrency { .init("qnt", name: "Quant", currencyCode: "QNT", symbol: nil, abbreviation: nil) }
    static var ars: DynamicCurrency { .init(
        "ars",
        name: "Argentine Peso",
        currencyCode: "ARS",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var lkr: DynamicCurrency { .init(
        "lkr",
        name: "Sri Lankan Rupee",
        currencyCode: "LKR",
        symbol: "₨",
        abbreviation: nil,
    ) }
    static var hnt: DynamicCurrency { .init("hnt", name: "Helium", currencyCode: "HNT", symbol: nil, abbreviation: nil)
    }

    static var sol: DynamicCurrency { .init("sol", name: "Solana", currencyCode: "SOL", symbol: "₾", abbreviation: nil)
    }

    static var ftm: DynamicCurrency { .init("ftm", name: "Fantom", currencyCode: "FTM", symbol: "F", abbreviation: nil)
    }

    static var ada: DynamicCurrency {
        .init("ada", name: "Cardano", currencyCode: "ADA", symbol: "₳", abbreviation: nil)
    }

    static var ldo: DynamicCurrency { .init(
        "ldo",
        name: "Lido DAO Token",
        currencyCode: "LDO",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var sit: DynamicCurrency { .init(
        "sit",
        name: "Slovenian Tolar",
        currencyCode: "SIT",
        symbol: "SIT",
        abbreviation: nil,
    ) }
    static var bhd: DynamicCurrency { .init(
        "bhd",
        name: "Bahraini Dinar",
        currencyCode: "BHD",
        symbol: ".د.ب",
        abbreviation: nil,
    ) }
    static var kcs: DynamicCurrency { .init("kcs", name: "Kucoin", currencyCode: "KCS", symbol: nil, abbreviation: nil)
    }

    static var nft: DynamicCurrency { .init("nft", name: "NFT", currencyCode: "NFT", symbol: nil, abbreviation: nil) }
    static var rpl: DynamicCurrency { .init(
        "rpl",
        name: "Rocket Pool",
        currencyCode: "RPL",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var twt: DynamicCurrency { .init(
        "twt",
        name: "Trust Wallet Token",
        currencyCode: "TWT",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var xmr: DynamicCurrency { .init("xmr", name: "Monero", currencyCode: "XMR", symbol: "ɱ", abbreviation: nil)
    }

    static var nzd: DynamicCurrency { .init(
        "nzd",
        name: "New Zealand Dollar",
        currencyCode: "NZD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var aave: DynamicCurrency {
        .init("aave", name: "Aave", currencyCode: "AAVE", symbol: nil, abbreviation: nil)
    }

    static var mgf: DynamicCurrency { .init(
        "mgf",
        name: "Malagasy Franc",
        currencyCode: "MGF",
        symbol: "FMG",
        abbreviation: nil,
    ) }
    static var ksm: DynamicCurrency { .init("ksm", name: "Kusama", currencyCode: "KSM", symbol: nil, abbreviation: nil)
    }

    static var huf: DynamicCurrency { .init(
        "huf",
        name: "Hungarian Forint",
        currencyCode: "HUF",
        symbol: "Ft",
        abbreviation: nil,
    ) }
    static var fim: DynamicCurrency { .init(
        "fim",
        name: "Finnish Markka",
        currencyCode: "FIM",
        symbol: "mk",
        abbreviation: nil,
    ) }
    static var sle: DynamicCurrency { .init(
        "sle",
        name: "Sierra Leonean Leone",
        currencyCode: "SLE",
        symbol: "Le",
        abbreviation: nil,
    ) }
    static var xec: DynamicCurrency { .init(
        "xec",
        name: "Eternal Coin",
        currencyCode: "XEC",
        symbol: "₭",
        abbreviation: nil,
    ) }
    static var one: DynamicCurrency { .init(
        "one",
        name: "Menlo One",
        currencyCode: "ONE",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var byn: DynamicCurrency { .init(
        "byn",
        name: "Belarusian Ruble",
        currencyCode: "BYN",
        symbol: "Br",
        abbreviation: nil,
    ) }
    static var php: DynamicCurrency { .init(
        "php",
        name: "Philippine Peso",
        currencyCode: "PHP",
        symbol: "₱",
        abbreviation: nil,
    ) }
    static var mina: DynamicCurrency {
        .init("mina", name: "Mina", currencyCode: "MINA", symbol: nil, abbreviation: nil)
    }

    static var crc: DynamicCurrency { .init(
        "crc",
        name: "Costa Rican Colon",
        currencyCode: "CRC",
        symbol: "₡",
        abbreviation: nil,
    ) }
    static var flow: DynamicCurrency {
        .init("flow", name: "Flow", currencyCode: "FLOW", symbol: nil, abbreviation: nil)
    }

    static var link: DynamicCurrency { .init(
        "link",
        name: "Chainlink",
        currencyCode: "LINK",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var srg: DynamicCurrency { .init(
        "srg",
        name: "Surinamese Guilder",
        currencyCode: "SRG",
        symbol: "ƒ",
        abbreviation: nil,
    ) }
    static var nlg: DynamicCurrency { .init(
        "nlg",
        name: "Dutch Guilder",
        currencyCode: "NLG",
        symbol: "ƒ",
        abbreviation: nil,
    ) }
    static var xaut: DynamicCurrency { .init(
        "xaut",
        name: "Tether Gold",
        currencyCode: "XAUT",
        symbol: "XAU",
        abbreviation: nil,
    ) }
    static var uah: DynamicCurrency { .init(
        "uah",
        name: "Ukrainian Hryvnia",
        currencyCode: "UAH",
        symbol: "₴",
        abbreviation: nil,
    ) }
    static var fkp: DynamicCurrency { .init(
        "fkp",
        name: "Falkland Island Pound",
        currencyCode: "FKP",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var tnd: DynamicCurrency { .init(
        "tnd",
        name: "Tunisian Dinar",
        currencyCode: "TND",
        symbol: "د.ت",
        abbreviation: nil,
    ) }
    static var ngn: DynamicCurrency { .init(
        "ngn",
        name: "Nigerian Naira",
        currencyCode: "NGN",
        symbol: "₦",
        abbreviation: nil,
    ) }
    static var cake: DynamicCurrency { .init(
        "cake",
        name: "PancakeSwap",
        currencyCode: "CAKE",
        symbol: "🍰",
        abbreviation: nil,
    ) }
    static var pab: DynamicCurrency { .init(
        "pab",
        name: "Panamanian Balboa",
        currencyCode: "PAB",
        symbol: "B/.",
        abbreviation: nil,
    ) }
    static var ugx: DynamicCurrency { .init(
        "ugx",
        name: "Ugandan Shilling",
        currencyCode: "UGX",
        symbol: "USh",
        abbreviation: nil,
    ) }
    static var vet: DynamicCurrency { .init(
        "vet",
        name: "Vechain",
        currencyCode: "VET",
        symbol: "VET",
        abbreviation: nil,
    ) }
    static var azn: DynamicCurrency { .init(
        "azn",
        name: "Azerbaijan Manat",
        currencyCode: "AZN",
        symbol: "₼",
        abbreviation: nil,
    ) }
    static var yer: DynamicCurrency { .init(
        "yer",
        name: "Yemeni Rial",
        currencyCode: "YER",
        symbol: "﷼",
        abbreviation: nil,
    ) }
    static var sll: DynamicCurrency { .init(
        "sll",
        name: "Sierra Leonean Leone",
        currencyCode: "SLL",
        symbol: "Le",
        abbreviation: nil,
    ) }
    static var algo: DynamicCurrency { .init(
        "algo",
        name: "Algorand",
        currencyCode: "ALGO",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var ghs: DynamicCurrency { .init(
        "ghs",
        name: "Ghanaian Cedi",
        currencyCode: "GHS",
        symbol: "₵",
        abbreviation: nil,
    ) }
    static var bake: DynamicCurrency { .init(
        "bake",
        name: "BakeryToken",
        currencyCode: "BAKE",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var htg: DynamicCurrency { .init(
        "htg",
        name: "Haitian Gourde",
        currencyCode: "HTG",
        symbol: "G",
        abbreviation: nil,
    ) }
    static var shp: DynamicCurrency { .init(
        "shp",
        name: "Saint Helenian Pound",
        currencyCode: "SHP",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var chf: DynamicCurrency { .init(
        "chf",
        name: "Swiss Franc",
        currencyCode: "CHF",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var mzn: DynamicCurrency { .init(
        "mzn",
        name: "Mozambican Metical",
        currencyCode: "MZN",
        symbol: "MT",
        abbreviation: nil,
    ) }
    static var woo: DynamicCurrency { .init(
        "woo",
        name: "WOO Network",
        currencyCode: "WOO",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var bob: DynamicCurrency { .init(
        "bob",
        name: "Bolivian Bolíviano",
        currencyCode: "BOB",
        symbol: "Bs.",
        abbreviation: nil,
    ) }
    static var inr: DynamicCurrency { .init(
        "inr",
        name: "Indian Rupee",
        currencyCode: "INR",
        symbol: "₹",
        abbreviation: nil,
    ) }
    static var twd: DynamicCurrency { .init(
        "twd",
        name: "Taiwan New Dollar",
        currencyCode: "TWD",
        symbol: "NT$",
        abbreviation: nil,
    ) }
    static var czk: DynamicCurrency { .init(
        "czk",
        name: "Czech Koruna",
        currencyCode: "CZK",
        symbol: "Kč",
        abbreviation: nil,
    ) }
    static var bch: DynamicCurrency { .init(
        "bch",
        name: "Bitcoin Cash",
        currencyCode: "BCH",
        symbol: "₿",
        abbreviation: nil,
    ) }
    static var atom: DynamicCurrency { .init(
        "atom",
        name: "Cosmos",
        currencyCode: "ATOM",
        symbol: "Φ",
        abbreviation: nil,
    ) }
    static var iep: DynamicCurrency { .init(
        "iep",
        name: "Irish Pound",
        currencyCode: "IEP",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var lrd: DynamicCurrency { .init(
        "lrd",
        name: "Liberian Dollar",
        currencyCode: "LRD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var skk: DynamicCurrency { .init(
        "skk",
        name: "Slovak Koruna",
        currencyCode: "SKK",
        symbol: "Sk",
        abbreviation: nil,
    ) }
    static var hkd: DynamicCurrency { .init(
        "hkd",
        name: "Hong Kong Dollar",
        currencyCode: "HKD",
        symbol: "HK$",
        abbreviation: nil,
    ) }
    static var usdp: DynamicCurrency { .init(
        "usdp",
        name: "USDP Stablecoin",
        currencyCode: "USDP",
        symbol: "$",
        abbreviation: "$USDP",
    ) }
    static var xdc: DynamicCurrency { .init(
        "xdc",
        name: "XDC Network",
        currencyCode: "XDC",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var xtz: DynamicCurrency { .init("xtz", name: "Tezos", currencyCode: "XTZ", symbol: nil, abbreviation: nil) }
    static var xaf: DynamicCurrency { .init(
        "xaf",
        name: "Central African CFA Franc BEAC",
        currencyCode: "XAF",
        symbol: "FCFA",
        abbreviation: nil,
    ) }
    static var egld: DynamicCurrency { .init(
        "egld",
        name: "Elrond",
        currencyCode: "EGLD",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var trl: DynamicCurrency { .init(
        "trl",
        name: "Turkish Lira",
        currencyCode: "TRL",
        symbol: "₤",
        abbreviation: nil,
    ) }
    static var xof: DynamicCurrency { .init(
        "xof",
        name: "CFA Franc",
        currencyCode: "XOF",
        symbol: "CFA",
        abbreviation: nil,
    ) }
    static var ang: DynamicCurrency { .init(
        "ang",
        name: "Dutch Guilder",
        currencyCode: "ANG",
        symbol: "ƒ",
        abbreviation: nil,
    ) }
    static var btcb: DynamicCurrency { .init(
        "btcb",
        name: "Bitcoin BEP2",
        currencyCode: "BTCB",
        symbol: "₿",
        abbreviation: nil,
    ) }
    static var xdr: DynamicCurrency { .init(
        "xdr",
        name: "IMF Special Drawing Rights",
        currencyCode: "XDR",
        symbol: "XDR",
        abbreviation: nil,
    ) }
    static var amp: DynamicCurrency { .init("amp", name: "Amp", currencyCode: "AMP", symbol: nil, abbreviation: nil) }
    static var xpd: DynamicCurrency { .init(
        "xpd",
        name: "Palladium Ounce",
        currencyCode: "XPD",
        symbol: "oz",
        abbreviation: nil,
    ) }
    static var svc: DynamicCurrency { .init(
        "svc",
        name: "Salvadoran Colon",
        currencyCode: "SVC",
        symbol: "₡",
        abbreviation: nil,
    ) }
    static var cad: DynamicCurrency { .init(
        "cad",
        name: "Canadian Dollar",
        currencyCode: "CAD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var tvd: DynamicCurrency { .init(
        "tvd",
        name: "Tuvaluan Dollar",
        currencyCode: "TVD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var doge: DynamicCurrency { .init(
        "doge",
        name: "Dogecoin",
        currencyCode: "DOGE",
        symbol: "Ð",
        abbreviation: nil,
    ) }
    static var kas: DynamicCurrency { .init("kas", name: "Kaspa", currencyCode: "KAS", symbol: nil, abbreviation: nil) }
    static var flr: DynamicCurrency { .init("flr", name: "FLARE", currencyCode: "FLR", symbol: nil, abbreviation: nil) }
    static var okb: DynamicCurrency { .init("okb", name: "Okex", currencyCode: "OKB", symbol: nil, abbreviation: nil) }
    static var esp: DynamicCurrency { .init(
        "esp",
        name: "Spanish Peseta",
        currencyCode: "ESP",
        symbol: "₧",
        abbreviation: nil,
    ) }
    static var tmt: DynamicCurrency { .init(
        "tmt",
        name: "Turkmenistani Manat",
        currencyCode: "TMT",
        symbol: "m",
        abbreviation: nil,
    ) }
    static var jod: DynamicCurrency { .init(
        "jod",
        name: "Jordanian Dinar",
        currencyCode: "JOD",
        symbol: "د.ا",
        abbreviation: nil,
    ) }
    static var wemix: DynamicCurrency { .init(
        "wemix",
        name: "WEMIX",
        currencyCode: "WEMIX",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var luf: DynamicCurrency { .init(
        "luf",
        name: "Luxembourg Franc",
        currencyCode: "LUF",
        symbol: "₣",
        abbreviation: nil,
    ) }
    static var nio: DynamicCurrency { .init(
        "nio",
        name: "Nicaraguan Cordoba",
        currencyCode: "NIO",
        symbol: "C$",
        abbreviation: nil,
    ) }
    static var ron: DynamicCurrency { .init(
        "ron",
        name: "Romanian Leu",
        currencyCode: "RON",
        symbol: "lei",
        abbreviation: nil,
    ) }
    static var mdl: DynamicCurrency { .init(
        "mdl",
        name: "Moldovan Leu",
        currencyCode: "MDL",
        symbol: "L",
        abbreviation: nil,
    ) }
    static var ghc: DynamicCurrency { .init(
        "ghc",
        name: "Ghanaian Cedi",
        currencyCode: "GHC",
        symbol: "¢",
        abbreviation: nil,
    ) }
    static var hnl: DynamicCurrency { .init(
        "hnl",
        name: "Honduran Lempira",
        currencyCode: "HNL",
        symbol: "L",
        abbreviation: nil,
    ) }
    static var myr: DynamicCurrency { .init(
        "myr",
        name: "Malaysian Ringgit",
        currencyCode: "MYR",
        symbol: "RM",
        abbreviation: nil,
    ) }
    static var mga: DynamicCurrency { .init(
        "mga",
        name: "Malagasy Ariary",
        currencyCode: "MGA",
        symbol: "Ar",
        abbreviation: nil,
    ) }
    static var gip: DynamicCurrency { .init(
        "gip",
        name: "Gibraltar Pound",
        currencyCode: "GIP",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var gala: DynamicCurrency {
        .init("gala", name: "Gala", currencyCode: "GALA", symbol: nil, abbreviation: nil)
    }

    static var byr: DynamicCurrency { .init(
        "byr",
        name: "Belarusian Ruble",
        currencyCode: "BYR",
        symbol: "Br",
        abbreviation: nil,
    ) }
    static var ordi: DynamicCurrency {
        .init("ordi", name: "Ordi", currencyCode: "ORDI", symbol: nil, abbreviation: nil)
    }

    static var idr: DynamicCurrency { .init(
        "idr",
        name: "Indonesian Rupiah",
        currencyCode: "IDR",
        symbol: "Rp",
        abbreviation: nil,
    ) }
    static var all: DynamicCurrency { .init(
        "all",
        name: "Albanian Lek",
        currencyCode: "ALL",
        symbol: "L",
        abbreviation: nil,
    ) }
    static var bif: DynamicCurrency { .init(
        "bif",
        name: "Burundian Franc",
        currencyCode: "BIF",
        symbol: "FBu",
        abbreviation: nil,
    ) }
    static var luna: DynamicCurrency {
        .init("luna", name: "Terra", currencyCode: "LUNA", symbol: "L", abbreviation: nil)
    }

    static var bsv: DynamicCurrency { .init(
        "bsv",
        name: "Bitcoin SV",
        currencyCode: "BSV",
        symbol: "₿",
        abbreviation: nil,
    ) }
    static var axs: DynamicCurrency { .init(
        "axs",
        name: "Axie Infinity",
        currencyCode: "AXS",
        symbol: "Ξ",
        abbreviation: nil,
    ) }
    static var eek: DynamicCurrency { .init(
        "eek",
        name: "Estonian Kroon",
        currencyCode: "EEK",
        symbol: "kr",
        abbreviation: nil,
    ) }
    static var cdf: DynamicCurrency { .init(
        "cdf",
        name: "Congolese Franc",
        currencyCode: "CDF",
        symbol: "FC",
        abbreviation: nil,
    ) }
    static var vef: DynamicCurrency { .init(
        "vef",
        name: "Venezuelan Bolívar",
        currencyCode: "VEF",
        symbol: "Bs.F",
        abbreviation: nil,
    ) }
    static var usdd: DynamicCurrency { .init(
        "usdd",
        name: "USDD",
        currencyCode: "USDD",
        symbol: "$",
        abbreviation: "$USDD",
    ) }
    static var etc: DynamicCurrency { .init(
        "etc",
        name: "Ethereum Classic",
        currencyCode: "ETC",
        symbol: "Ξ",
        abbreviation: nil,
    ) }
    static var frf: DynamicCurrency { .init(
        "frf",
        name: "French Franc",
        currencyCode: "FRF",
        symbol: "₣",
        abbreviation: nil,
    ) }
    static var kgs: DynamicCurrency { .init(
        "kgs",
        name: "Kyrgyzstani Som",
        currencyCode: "KGS",
        symbol: "с",
        abbreviation: nil,
    ) }
    static var zwd: DynamicCurrency { .init(
        "zwd",
        name: "Zimbabwean Dollar",
        currencyCode: "ZWD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var ved: DynamicCurrency { .init("ved", name: "VED", currencyCode: "VED", symbol: nil, abbreviation: nil) }
    static var amd: DynamicCurrency { .init(
        "amd",
        name: "Armenian Dram",
        currencyCode: "AMD",
        symbol: "֏",
        abbreviation: nil,
    ) }
    static var btc: DynamicCurrency {
        .init("btc", name: "Bitcoin", currencyCode: "BTC", symbol: "₿", abbreviation: nil)
    }

    static var kes: DynamicCurrency { .init(
        "kes",
        name: "Kenyan Shilling",
        currencyCode: "KES",
        symbol: "KSh",
        abbreviation: nil,
    ) }
    static var enj: DynamicCurrency { .init(
        "enj",
        name: "Enjin Coin",
        currencyCode: "ENJ",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var klay: DynamicCurrency { .init(
        "klay",
        name: "Klaytn",
        currencyCode: "KLAY",
        symbol: "KLAY",
        abbreviation: nil,
    ) }
    static var std: DynamicCurrency { .init(
        "std",
        name: "Sao Tomean Dobra",
        currencyCode: "STD",
        symbol: "Db",
        abbreviation: nil,
    ) }
    static var cfx: DynamicCurrency {
        .init("cfx", name: "Conflux", currencyCode: "CFX", symbol: nil, abbreviation: nil)
    }

    static var lbp: DynamicCurrency { .init(
        "lbp",
        name: "Lebanese Pound",
        currencyCode: "LBP",
        symbol: "ل.ل",
        abbreviation: nil,
    ) }
    static var xpf: DynamicCurrency { .init(
        "xpf",
        name: "CFP Franc",
        currencyCode: "XPF",
        symbol: "₣",
        abbreviation: nil,
    ) }
    static var nok: DynamicCurrency { .init(
        "nok",
        name: "Norwegian Krone",
        currencyCode: "NOK",
        symbol: "kr",
        abbreviation: nil,
    ) }
    static var akt: DynamicCurrency { .init(
        "akt",
        name: "Akash Network",
        currencyCode: "AKT",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var gmd: DynamicCurrency { .init(
        "gmd",
        name: "Gambian Dalasi",
        currencyCode: "GMD",
        symbol: "D",
        abbreviation: nil,
    ) }
    static var sdg: DynamicCurrency { .init(
        "sdg",
        name: "Sudanese Pound",
        currencyCode: "SDG",
        symbol: "£",
        abbreviation: nil,
    ) }
    static var fei: DynamicCurrency { .init(
        "fei",
        name: "Fei USD",
        currencyCode: "FEI",
        symbol: "$",
        abbreviation: "$FEI",
    ) }
    static var zil: DynamicCurrency { .init(
        "zil",
        name: "Zilliqa",
        currencyCode: "ZIL",
        symbol: "ZIL",
        abbreviation: nil,
    ) }
    static var val: DynamicCurrency { .init(
        "val",
        name: "Vatican City Lira",
        currencyCode: "VAL",
        symbol: "₤",
        abbreviation: nil,
    ) }
    static var mbx: DynamicCurrency { .init(
        "mbx",
        name: "MobieCoin",
        currencyCode: "MBX",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var matic: DynamicCurrency { .init(
        "matic",
        name: "Polygon",
        currencyCode: "MATIC",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var bwp: DynamicCurrency { .init(
        "bwp",
        name: "Botswana Pula",
        currencyCode: "BWP",
        symbol: "P",
        abbreviation: nil,
    ) }
    static var dai: DynamicCurrency { .init("dai", name: "DAI", currencyCode: "DAI", symbol: nil, abbreviation: nil) }
    static var nad: DynamicCurrency { .init(
        "nad",
        name: "Namibian Dollar",
        currencyCode: "NAD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var lak: DynamicCurrency {
        .init("lak", name: "Lao Kip", currencyCode: "LAK", symbol: "₭", abbreviation: nil)
    }

    static var tzs: DynamicCurrency { .init(
        "tzs",
        name: "Tanzanian Shilling",
        currencyCode: "TZS",
        symbol: "TSh",
        abbreviation: nil,
    ) }
    static var mkd: DynamicCurrency { .init(
        "mkd",
        name: "Macedonian Denar",
        currencyCode: "MKD",
        symbol: "ден",
        abbreviation: nil,
    ) }
    static var bsd: DynamicCurrency { .init(
        "bsd",
        name: "Bahamian Dollar",
        currencyCode: "BSD",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var ht: DynamicCurrency {
        .init("ht", name: "Huobi Token", currencyCode: "HT", symbol: nil, abbreviation: nil)
    }

    static var gel: DynamicCurrency { .init(
        "gel",
        name: "Georgian Lari",
        currencyCode: "GEL",
        symbol: "₾",
        abbreviation: nil,
    ) }
    static var kmf: DynamicCurrency { .init(
        "kmf",
        name: "Comorian Franc",
        currencyCode: "KMF",
        symbol: "CF",
        abbreviation: nil,
    ) }
    static var wst: DynamicCurrency { .init(
        "wst",
        name: "Samoan Tala",
        currencyCode: "WST",
        symbol: "WS$",
        abbreviation: nil,
    ) }
    static var lunc: DynamicCurrency {
        .init("lunc", name: "LUNC", currencyCode: "LUNC", symbol: nil, abbreviation: nil)
    }

    static var lyd: DynamicCurrency { .init(
        "lyd",
        name: "Libyan Dinar",
        currencyCode: "LYD",
        symbol: "LD",
        abbreviation: nil,
    ) }
    static var isk: DynamicCurrency { .init(
        "isk",
        name: "Icelandic Krona",
        currencyCode: "ISK",
        symbol: "kr",
        abbreviation: nil,
    ) }
    static var fjd: DynamicCurrency { .init(
        "fjd",
        name: "Fijian Dollar",
        currencyCode: "FJD",
        symbol: "FJ$",
        abbreviation: nil,
    ) }
    static var zwl: DynamicCurrency { .init(
        "zwl",
        name: "Zimbabwean Dollar",
        currencyCode: "ZWL",
        symbol: "$",
        abbreviation: nil,
    ) }
    static var leo: DynamicCurrency { .init(
        "leo",
        name: "LEOcoin",
        currencyCode: "LEO",
        symbol: "LEO",
        abbreviation: nil,
    ) }
    static var top: DynamicCurrency { .init(
        "top",
        name: "Tongan Pa'anga",
        currencyCode: "TOP",
        symbol: "T$",
        abbreviation: nil,
    ) }
    static var sos: DynamicCurrency { .init(
        "sos",
        name: "Somali Shilling",
        currencyCode: "SOS",
        symbol: "S",
        abbreviation: nil,
    ) }
    static var xem: DynamicCurrency { .init("xem", name: "NEM", currencyCode: "XEM", symbol: "XEM", abbreviation: nil) }
    static var btg: DynamicCurrency { .init(
        "btg",
        name: "Bitcoin Gold",
        currencyCode: "BTG",
        symbol: "₿",
        abbreviation: nil,
    ) }
    static var awg: DynamicCurrency { .init(
        "awg",
        name: "Aruban or Dutch Guilder",
        currencyCode: "AWG",
        symbol: "ƒ",
        abbreviation: nil,
    ) }
    static var waves: DynamicCurrency { .init(
        "waves",
        name: "Waves",
        currencyCode: "WAVES",
        symbol: nil,
        abbreviation: nil,
    ) }
    static var rol: DynamicCurrency { .init(
        "rol",
        name: "Romanian Leu",
        currencyCode: "ROL",
        symbol: "lei",
        abbreviation: nil,
    ) }
    static var brl: DynamicCurrency { .init(
        "brl",
        name: "Brazilian Real",
        currencyCode: "BRL",
        symbol: "R$",
        abbreviation: nil,
    ) }
    
    var id = ""
    var name = ""
    var currencyCode = ""
    var symbol: String?
    var abbreviation: String?
    var isGeneral = false
    
    var shortCode: String {
        symbol ?? abbreviation ?? currencyCode
    }
    
    init(
        _ id: String = UUID().uuidString,
        name: String,
        currencyCode: String,
        symbol: String?,
        abbreviation: String?,
        isGeneral: Bool = false,
    ) {
        self.id = id
        self.name = name
        self.currencyCode = currencyCode
        self.symbol = symbol
        self.abbreviation = abbreviation
        self.isGeneral = isGeneral
    }
    
    func filtered(query: String) -> Bool {
        name.localized.lowercased().contains(query)
            || currencyCode.lowercased().contains(query)
            || symbol?.lowercased().contains(query) ?? false
            || abbreviation?.lowercased().contains(query) ?? false
    }
}

extension [DynamicCurrency] {
    static var `default`: [DynamicCurrency] {
        [
            .usd,
            .rub,
            .gel,
            .kgs,
            .try,
            .eur,
            .czk,
            .usdt,
            .jpy,
            .uah,
            .byn,
            .ars,
            .gbp,
            .aud,
            .cad,
            .btc,
            .eth,
            .usdc,
            .dai,
            .twt,
            .xmr,
            .bnb,
            .xrp,
            .doge,
            .matic,
            .sol,
            .ltc,
            .trx,
            .shib,
            .etc,
            ._1000sats,
            .bgn,
            .veb,
            .ats,
            .mtl,
            .near,
            .hrk,
            .mmk,
            .jmd,
            .dot,
            .cspr,
            .paxg,
            .cve,
            .mru,
            .mro,
            .djf,
            .zec,
            .bat,
            .fil,
            .jep,
            .imp,
            .gusd,
            .kyd,
            .dfi,
            .hbar,
            .mkr,
            .srd,
            .agix,
            .pln,
            .ape,
            .thb,
            .dydx,
            .fxs,
            .ltl,
            .zwg,
            .egp,
            .gno,
            .bsw,
            .crv,
            .pepe,
            .ton,
            .vuv,
            .xcd,
            .stn,
            .inch,
            .sbd,
            .theta,
            .grd,
            .clp,
            .qtum,
            .uni,
            .zmw,
            .gtq,
            .syp,
            .frax,
            .gmx,
            .bnd,
            .gt,
            .knc,
            .xch,
            .lsl,
            .sgd,
            .tusd,
            .btn,
            .mop,
            .cnh,
            .bam,
            .kpw,
            .xlm,
            .omr,
            .kda,
            .pkr,
            .aoa,
            .zar,
            .mana,
            .gnf,
            .krw,
            .sek,
            .hot,
            .vnd,
            .szl,
            .avax,
            .ftt,
            .aed,
            .ggp,
            .sand,
            .mur,
            .mad,
            .arb,
            .xag,
            .ttd,
            .tmm,
            .xbt,
            .sdd,
            .iqd,
            .pgk,
            .dash,
            .mnt,
            .khr,
            .nexo,
            .bmd,
            .uzs,
            .etb,
            .itl,
            .comp,
            .lvl,
            .tjs,
            .snx,
            .zmk,
            .icp,
            .cro,
            .busd,
            .cyp,
            .uyu,
            .dkk,
            .bzd,
            .cuc,
            .pen,
            .dzd,
            .kava,
            .qar,
            .rune,
            .apt,
            .afn,
            .xau,
            .eos,
            .mxn,
            .lrc,
            .btt,
            .bbd,
            .sar,
            .rsd,
            .cvx,
            .kzt,
            .bef,
            .mzm,
            .bdt,
            .azm,
            .xpt,
            .pyg,
            .irr,
            .cop,
            .grt,
            .dem,
            .chz,
            .imx,
            .ves,
            .gyd,
            .scr,
            .celo,
            .spl,
            .ern,
            .mvr,
            .ils,
            .npr,
            .cny,
            .rwf,
            .cup,
            .pte,
            .ar,
            .op,
            .dcr,
            .inj,
            .stx,
            .mxv,
            .dop,
            .rvn,
            .sui,
            .kwd,
            .neo,
            .mwk,
            .qnt,
            .lkr,
            .hnt,
            .ftm,
            .ada,
            .ldo,
            .sit,
            .bhd,
            .kcs,
            .nft,
            .rpl,
            .nzd,
            .aave,
            .mgf,
            .ksm,
            .huf,
            .fim,
            .sle,
            .xec,
            .one,
            .php,
            .mina,
            .crc,
            .flow,
            .link,
            .srg,
            .nlg,
            .xaut,
            .fkp,
            .tnd,
            .ngn,
            .cake,
            .pab,
            .ugx,
            .vet,
            .azn,
            .yer,
            .sll,
            .algo,
            .ghs,
            .bake,
            .htg,
            .shp,
            .chf,
            .mzn,
            .woo,
            .bob,
            .inr,
            .twd,
            .bch,
            .atom,
            .iep,
            .lrd,
            .skk,
            .hkd,
            .usdp,
            .xdc,
            .xtz,
            .xaf,
            .egld,
            .trl,
            .xof,
            .ang,
            .btcb,
            .xdr,
            .amp,
            .xpd,
            .svc,
            .tvd,
            .kas,
            .flr,
            .okb,
            .esp,
            .tmt,
            .jod,
            .wemix,
            .luf,
            .nio,
            .ron,
            .mdl,
            .ghc,
            .hnl,
            .myr,
            .mga,
            .gip,
            .gala,
            .byr,
            .ordi,
            .idr,
            .all,
            .bif,
            .luna,
            .bsv,
            .axs,
            .eek,
            .cdf,
            .vef,
            .usdd,
            .frf,
            .zwd,
            .ved,
            .amd,
            .kes,
            .enj,
            .klay,
            .std,
            .cfx,
            .lbp,
            .xpf,
            .nok,
            .akt,
            .gmd,
            .sdg,
            .fei,
            .zil,
            .val,
            .mbx,
            .bwp,
            .nad,
            .lak,
            .tzs,
            .mkd,
            .bsd,
            .ht,
            .kmf,
            .wst,
            .lunc,
            .lyd,
            .isk,
            .fjd,
            .zwl,
            .leo,
            .top,
            .sos,
            .xem,
            .btg,
            .awg,
            .waves,
            .rol,
            .brl,
        ]
    }
}
