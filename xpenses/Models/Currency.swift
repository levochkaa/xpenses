// Currency.swift

import SwiftUI

enum Currency: String, Identifiable, CaseIterable, Codable {
    case usd, eur, gbp, rub, uah, pln, kzt, jpy, cny, afn, all, dzd, aoa, xcd, ars, amd, awg, shp, aud, azn, bsd, bhd
    case btn, inr, bob, bam, bwp, brl, bnd, sgd, bgn, cad, cve, kyd, xaf, clp, cop, kmf, cdf, nzd, crc, czk, bmd, bzd
    case dkk, djf, dop, egp, ern, szl, zar, etb, fkp, fjd, xpf, gmd, gel, ghs, gip, gtq, gnf, gyd, htg, hnl, hkd, huf
    case isk, idr, irr, iqd, ils, jmd, jod, kes, kpw, kwd, kgs, lak, lbp, lsl, lrd, lyd, chf, mop, mga, mwk, xof, bdt
    case myr, mvr, mru, mur, mxn, mdl, mnt, mad, mzd, mmk, nad, npr, nio, ngn, mkd, nok, omr, pkr, pab, pgk, pyg, pen
    case php, qar, ron, rwf, wst, stn, sar, rsd, scr, sle, ang, sbd, sos, ssp, lkr, sdg, srd, sek, syp, twd, tjs, bbd
    case tzs, thb, top, ttd, tnd, tmt, ugx, aed, uyu, uzs, vuv, ves, ved, vnd, yer, zmw, byn, `try`
    
    var id: String { rawValue }
    var name: String { rawValue }
    var code: String { name.uppercased() }
    var shortCode: String {
        switch self {
            case .xcd, .ars, .aud, .bsd, .bbd, .bzd, .bmd, .usd, .bnd, .sgd, .cad, .cve, .kyd, .clp, .cop, .nzd, .dop,
                    .fjd, .gyd, .hkd, .jmd, .lrd, .mxn, .nad, .wst, .sbd, .srd, .twd, .ttd, .uyu: "$"
            case .xof, .xaf, .kmf, .cdf, .djf, .gnf, .chf, .rwf: "Fr"
            case .mur, .npr, .pkr, .scr, .lkr: "Re"
            case .shp, .gbp, .fkp, .gip: "£"
            case .dkk, .isk, .nok, .sek: "kr"
            case .kes, .sos, .tzs, .ugx: "Sh"
            case .mwk, .mmk, .pgk, .zmw: "K"
            case .ssp, .sdg, .syp: "LS"
            case .szl, .hnl, .lsl: "L"
            case .irr, .sar, .yer: "Rl"
            case .awg, .ang: "ƒ"
            case .mdl, .ron: "Leu"
            case .rub: "₽"
            case .afn: "؋"
            case .eur: "€"
            case .all: "Lek"
            case .dzd: "DA"
            case .aoa: "Kz"
            case .amd: "֏"
            case .azn: "₼"
            case .bhd: "BD"
            case .bdt: "৳"
            case .byn: "Br"
            case .btn: "Nu"
            case .inr: "₹"
            case .bob: "Bs"
            case .bam: "KM"
            case .bwp: "P"
            case .brl: "R$"
            case .bgn: "Lev"
            case .cny: "¥"
            case .crc: "₡"
            case .czk: "Kč"
            case .egp: "LE"
            case .ern: "Nkf"
            case .zar: "R"
            case .etb: "Br"
            case .xpf: "₣"
            case .gmd: "D"
            case .gel: "₾"
            case .ghs: "₵"
            case .gtq: "Q"
            case .htg: "G"
            case .huf: "Ft"
            case .idr: "Rp"
            case .iqd: "ID"
            case .ils: "₪"
            case .jpy: "¥"
            case .jod: "JD"
            case .kzt: "₸"
            case .kpw: "₩"
            case .kwd: "KD"
            case .kgs: "som"
            case .lak: "₭"
            case .lbp: "LL"
            case .lyd: "LD"
            case .mop: "MOP$"
            case .mga: "Ar"
            case .myr: "RM"
            case .mvr: "Rf"
            case .mru: "UM"
            case .mnt: "₮"
            case .mad: "DH"
            case .mzd: "Mt"
            case .nio: "C$"
            case .ngn: "₦"
            case .mkd: "DEN"
            case .try: "₺"
            case .omr: "RO"
            case .pab: "B/"
            case .pyg: "₲"
            case .pen: "S/"
            case .php: "₱"
            case .pln: "zł"
            case .qar: "QR"
            case .stn: "Db"
            case .rsd: "DIN"
            case .sle: "Le"
            case .tjs: "SM"
            case .thb: "฿"
            case .top: "T$"
            case .tnd: "DT"
            case .tmt: "m"
            case .uah: "₴"
            case .aed: "Dh"
            case .uzs: "soum"
            case .vuv: "VT"
            case .ves: "Bs.S"
            case .ved: "Bs.D"
            case .vnd: "₫"
        }
    }
    
    func filtered(query: String) -> Bool {
        name.lowercased().contains(query)
        || shortCode.lowercased().contains(query)
    }
}
