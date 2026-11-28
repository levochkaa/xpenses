// CategorySymbol.swift

import Foundation

/// Every icon the category editor offers, grouped by theme in this order. The first ones share their raw values
/// with `CategoryIcon`, which the record stores; the rest live in `CategorySymbols` and fall back to `stored`.
enum CategorySymbol: String, Identifiable, CaseIterable {
    // Money
    case dollarsign, eurosign, sterlingsign, yensign, rupeesign, rublesign, bitcoinsign
    case banknote, creditcard, briefcase, storefront, chart, percent, refund, bank, shield, bill, giftcard
    // Food and shopping
    case basket, cart, bag, forkKnife, takeout, coffee, wineglass, cake
    // Transport and travel
    case carSide, fuel, parking, bus, tram, train, ferry, scooter, bicycle
    case airplane, suitcase, beach, globe, bed
    // Home
    case house, key, sofa, flame, bolt, drop, wifi, simcard, phone, laptop, cloud, tv, wrench, leaf
    // Health and care
    case pill, firstAid, stethoscope, heart, dumbbell, running, scissors, tshirt
    // Family
    case family, stroller, teddybear, pawprint, people, gift, trophy
    // Leisure
    case gamecontroller, film, ticket, music, headphones, book, graduationcap, palette, camera

    var id: String { rawValue }

    /// Filled SF Symbol for colored tiles, widgets and the Live Activity.
    var filledImage: String { info.image }

    /// The icon the record keeps, which versions without this symbol show.
    var stored: CategoryIcon { info.stored }

    /// For VoiceOver.
    var name: LocalizedStringResource {
        switch self {
        case .dollarsign: "Dollar sign"
        case .eurosign: "Euro sign"
        case .sterlingsign: "Pound sign"
        case .yensign: "Yen sign"
        case .rupeesign: "Rupee sign"
        case .rublesign: "Ruble sign"
        case .bitcoinsign: "Bitcoin"
        case .banknote: "Banknote"
        case .creditcard: "Credit card"
        case .briefcase: "Briefcase"
        case .storefront: "Storefront"
        case .chart: "Chart"
        case .percent: "Percent"
        case .refund: "Return arrow"
        case .bank: "Bank"
        case .shield: "Shield"
        case .bill: "Bill"
        case .giftcard: "Gift card"
        case .basket: "Basket"
        case .cart: "Cart"
        case .bag: "Bag"
        case .forkKnife: "Fork knife"
        case .takeout: "Takeout"
        case .coffee: "Coffee cup"
        case .wineglass: "Wine glass"
        case .cake: "Cake"
        case .carSide: "Car"
        case .fuel: "Fuel pump"
        case .parking: "Parking sign"
        case .bus: "Bus"
        case .tram: "Tram"
        case .train: "Train"
        case .ferry: "Ferry"
        case .scooter: "Scooter"
        case .bicycle: "Bicycle"
        case .airplane: "Airplane"
        case .suitcase: "Suitcase"
        case .beach: "Beach umbrella"
        case .globe: "Globe"
        case .bed: "Bed"
        case .house: "House"
        case .key: "Key"
        case .sofa: "Sofa"
        case .flame: "Flame"
        case .bolt: "Lightning bolt"
        case .drop: "Water drop"
        case .wifi: "Wi-Fi"
        case .simcard: "SIM card"
        case .phone: "Phone"
        case .laptop: "Laptop"
        case .cloud: "Cloud"
        case .tv: "TV"
        case .wrench: "Tools"
        case .leaf: "Leaf"
        case .pill: "Pill"
        case .firstAid: "First aid kit"
        case .stethoscope: "Stethoscope"
        case .heart: "Heart"
        case .dumbbell: "Dumbbell"
        case .running: "Runner"
        case .scissors: "Scissors"
        case .tshirt: "T-Shirt"
        case .family: "Parent and child"
        case .stroller: "Stroller"
        case .teddybear: "Teddy bear"
        case .pawprint: "Paw print"
        case .people: "People"
        case .gift: "Gift"
        case .trophy: "Trophy"
        case .gamecontroller: "Game controller"
        case .film: "Film"
        case .ticket: "Ticket"
        case .music: "Music note"
        case .headphones: "Headphones"
        case .book: "Book"
        case .graduationcap: "Graduation cap"
        case .palette: "Palette"
        case .camera: "Camera"
        }
    }

    private var info: (image: String, stored: CategoryIcon) {
        switch self {
        case .dollarsign: ("dollarsign", .dollarsign)
        case .eurosign: ("eurosign", .dollarsign)
        case .sterlingsign: ("sterlingsign", .dollarsign)
        case .yensign: ("yensign", .dollarsign)
        case .rupeesign: ("indianrupeesign", .dollarsign)
        case .rublesign: ("rublesign", .dollarsign)
        case .bitcoinsign: ("bitcoinsign", .dollarsign)
        case .banknote: ("banknote.fill", .banknote)
        case .creditcard: ("creditcard.fill", .creditcard)
        case .briefcase: ("briefcase.fill", .dollarsign)
        case .storefront: ("storefront.fill", .banknote)
        case .chart: ("chart.line.uptrend.xyaxis", .percent)
        case .percent: ("percent", .percent)
        case .refund: ("arrow.uturn.backward", .percent)
        case .bank: ("building.columns.fill", .percent)
        case .shield: ("shield.fill", .percent)
        case .bill: ("doc.text.fill", .creditcard)
        case .giftcard: ("giftcard.fill", .gift)
        case .basket: ("basket.fill", .basket)
        case .cart: ("cart.fill", .basket)
        case .bag: ("bag.fill", .basket)
        case .forkKnife: ("fork.knife", .forkKnife)
        case .takeout: ("takeoutbag.and.cup.and.straw.fill", .forkKnife)
        case .coffee: ("cup.and.saucer.fill", .forkKnife)
        case .wineglass: ("wineglass.fill", .wineglass)
        case .cake: ("birthday.cake.fill", .gift)
        case .carSide: ("car.side.fill", .carSide)
        case .fuel: ("fuelpump.fill", .carSide)
        case .parking: ("parkingsign", .carSide)
        case .bus: ("bus.fill", .bus)
        case .tram: ("tram.fill", .bus)
        case .train: ("train.side.front.car", .bus)
        case .ferry: ("ferry.fill", .bus)
        case .scooter: ("scooter", .scooter)
        case .bicycle: ("bicycle", .scooter)
        case .airplane: ("airplane", .airplane)
        case .suitcase: ("suitcase.fill", .airplane)
        case .beach: ("beach.umbrella.fill", .airplane)
        case .globe: ("globe.europe.africa.fill", .airplane)
        case .bed: ("bed.double.fill", .airplane)
        case .house: ("house.fill", .house)
        case .key: ("key.fill", .house)
        case .sofa: ("sofa.fill", .house)
        case .flame: ("flame.fill", .flame)
        case .bolt: ("bolt.fill", .house)
        case .drop: ("drop.fill", .house)
        case .wifi: ("wifi", .simcard)
        case .simcard: ("simcard.fill", .simcard)
        case .phone: ("iphone", .simcard)
        case .laptop: ("laptopcomputer", .creditcard)
        case .cloud: ("cloud.fill", .creditcard)
        case .tv: ("tv.fill", .gamecontroller)
        case .wrench: ("wrench.and.screwdriver.fill", .house)
        case .leaf: ("leaf.fill", .house)
        case .pill: ("pill.fill", .pill)
        case .firstAid: ("cross.case.fill", .pill)
        case .stethoscope: ("stethoscope", .pill)
        case .heart: ("heart.fill", .pill)
        case .dumbbell: ("dumbbell.fill", .flame)
        case .running: ("figure.run", .flame)
        case .scissors: ("scissors", .tshirt)
        case .tshirt: ("tshirt.fill", .tshirt)
        case .family: ("figure.and.child.holdinghands", .house)
        case .stroller: ("stroller.fill", .house)
        case .teddybear: ("teddybear.fill", .gift)
        case .pawprint: ("pawprint.fill", .house)
        case .people: ("person.2.fill", .gift)
        case .gift: ("gift.fill", .gift)
        case .trophy: ("trophy.fill", .gift)
        case .gamecontroller: ("gamecontroller.fill", .gamecontroller)
        case .film: ("film.fill", .gamecontroller)
        case .ticket: ("ticket.fill", .gamecontroller)
        case .music: ("music.note", .gamecontroller)
        case .headphones: ("headphones", .gamecontroller)
        case .book: ("book.fill", .gamecontroller)
        case .graduationcap: ("graduationcap.fill", .simcard)
        case .palette: ("paintpalette.fill", .gamecontroller)
        case .camera: ("camera.fill", .gamecontroller)
        }
    }

    /// The symbol a category shows: the one saved in `CategorySymbols` while the record still keeps its fallback,
    /// else the record's own icon. A version without that symbol that changes the icon changes the record, so the
    /// record wins then.
    static func of(_ icon: CategoryIcon, saved: String?) -> CategorySymbol {
        if let saved = saved.flatMap(CategorySymbol.init(rawValue:)), saved.stored == icon { return saved }
        return icon.symbol
    }
}
