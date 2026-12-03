import Foundation

enum HearthMethod: String, Codable, CaseIterable, Identifiable {
    case castIron, charcoal, reverseSear, sousVide
    var id: String { rawValue }
    var title: String {
        switch self {
        case .castIron: "Cast iron"
        case .charcoal: "Charcoal"
        case .reverseSear: "Reverse sear"
        case .sousVide: "Sous vide & sear"
        }
    }
    var icon: String {
        switch self {
        case .castIron: "circle.hexagongrid"
        case .charcoal: "flame"
        case .reverseSear: "arrow.clockwise"
        case .sousVide: "drop"
        }
    }
}

enum HearthDoneness: String, Codable, CaseIterable, Identifiable {
    case rare, mediumRare, medium, mediumWell, wellDone
    var id: String { rawValue }
    var title: String {
        switch self {
        case .rare: "Rare"
        case .mediumRare: "Medium rare"
        case .medium: "Medium"
        case .mediumWell: "Medium well"
        case .wellDone: "Well done"
        }
    }
}

enum HearthSide: String, Codable, CaseIterable, Identifiable {
    case potato, greens, mushrooms, roots
    var id: String { rawValue }
    var title: String {
        switch self {
        case .potato: "Crisp potatoes"
        case .greens: "Bitter greens"
        case .mushrooms: "Roasted mushrooms"
        case .roots: "Roasted roots"
        }
    }
}

enum HearthSauce: String, Codable, CaseIterable, Identifiable {
    case jus, herb, pepper, mustard
    var id: String { rawValue }
    var title: String {
        switch self {
        case .jus: "Pan jus"
        case .herb: "Herb dressing"
        case .pepper: "Peppercorn cream"
        case .mustard: "Wholegrain mustard"
        }
    }
}

struct HearthPairing: Identifiable {
    let cutID: String
    let method: HearthMethod
    let side: HearthSide
    let sauce: HearthSauce
    let kitchenLoad: Int
    let garnishCost: Int
    let balance: String
    let note: String
    var id: String { [cutID, method.rawValue, side.rawValue, sauce.rawValue].joined(separator: ".") }

    static func entries(for cutID: String, method: HearthMethod) -> [Self] {
        guard let entries = index[cutID],
              let methodIndex = HearthMethod.allCases.firstIndex(of: method) else { return [] }
        let count = HearthSide.allCases.count * HearthSauce.allCases.count
        let range = methodIndex * count..<(methodIndex + 1) * count
        guard range.upperBound <= entries.count else { return [] }
        return entries[range].map { $0() }
    }

    static func resolve(_ dish: HearthDish) -> Self? {
        guard let entries = index[dish.cutID],
              let method = HearthMethod.allCases.firstIndex(of: dish.method),
              let side = HearthSide.allCases.firstIndex(of: dish.side),
              let sauce = HearthSauce.allCases.firstIndex(of: dish.sauce) else { return nil }
        let offset = (method * HearthSide.allCases.count + side) * HearthSauce.allCases.count + sauce
        return entries.indices.contains(offset) ? entries[offset]() : nil
    }
}

struct HearthCut: Codable, Identifiable {
    let id: String
    let name: String
    let tier: String
    let note: String
    let price: Int
    let yieldPercent: Int
    let richness: String
    let method: HearthMethod
    let doneness: HearthDoneness
}

struct HearthSupplier: Codable, Identifiable {
    let id: String
    let name: String
    let region: String
    let leadDays: Int
    let priceFactor: Int
    let cuts: [String]

    func quote(for cut: HearthCut) -> Int { (cut.price * priceFactor + 50) / 100 }
}

struct HearthCatalog: Codable {
    let version: Int
    let cuts: [HearthCut]
    let suppliers: [HearthSupplier]

    static let bundled: Self = {
        guard let url = Bundle.main.url(forResource: "hearth-catalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let catalog = try? JSONDecoder().decode(Self.self, from: data),
              catalog.isUsable else {
            preconditionFailure("The bundled cut catalog is missing or invalid.")
        }
        return catalog
    }()

    var isUsable: Bool {
        let ids = Set(cuts.map(\.id))
        return version == 1 && cuts.count == ids.count && ids == Set(HearthPairing.index.keys)
            && cuts.allSatisfy {
                !$0.name.isEmpty && $0.name.count <= 80 && !$0.note.isEmpty && $0.note.count <= 350
                    && !$0.tier.isEmpty && $0.tier.count <= 50 && (1...500).contains($0.price)
                    && (1...100).contains($0.yieldPercent)
            }
            && !suppliers.isEmpty && suppliers.count <= 50
            && Set(suppliers.map(\.id)).count == suppliers.count
            && Set(suppliers.flatMap(\.cuts)) == ids
            && suppliers.allSatisfy {
                !$0.id.isEmpty && !$0.name.isEmpty && $0.name.count <= 80 && $0.region.count <= 120
                    && (0...60).contains($0.leadDays) && (50...500).contains($0.priceFactor)
                    && !$0.cuts.isEmpty && Set($0.cuts).count == $0.cuts.count && Set($0.cuts).isSubset(of: ids)
            }
    }

    func cut(_ id: String) -> HearthCut? { cuts.first { $0.id == id } }
    func supplier(_ id: String) -> HearthSupplier? { suppliers.first { $0.id == id } }
}

enum HearthAging: String, Codable, CaseIterable, Identifiable {
    case fresh, wet21, dry28, dry45
    var id: String { rawValue }
    var title: String {
        switch self {
        case .fresh: "Fresh"
        case .wet21: "21-day wet age"
        case .dry28: "28-day dry age"
        case .dry45: "45-day dry age"
        }
    }
    var days: Int {
        switch self {
        case .fresh: 0
        case .wet21: 21
        case .dry28: 28
        case .dry45: 45
        }
    }
    var trim: Int {
        switch self {
        case .fresh: 0
        case .wet21: 2
        case .dry28: 12
        case .dry45: 20
        }
    }
}

enum HearthRoomStyle: String, Codable, CaseIterable, Identifiable {
    case neighborhood, chophouse, tastingRoom
    var id: String { rawValue }
    var title: String {
        switch self {
        case .neighborhood: "Neighborhood room"
        case .chophouse: "House chophouse"
        case .tastingRoom: "Signature dining room"
        }
    }
    var stationCapacity: Int {
        switch self {
        case .neighborhood: 70
        case .chophouse: 165
        case .tastingRoom: 300
        }
    }
    var startingSeats: Int {
        switch self {
        case .neighborhood: 18
        case .chophouse: 36
        case .tastingRoom: 64
        }
    }
}

struct HearthRoom: Codable, Identifiable {
    var id = UUID()
    var name: String
    var style: HearthRoomStyle
    var seats: Int
}

struct HearthLot: Codable, Identifiable {
    var id = UUID()
    let roomID: UUID
    let cutID: String
    let supplierName: String
    let rawPortions: Int
    let unitQuote: Int
    let aging: HearthAging
    let delivery: Date
    let yieldPercent: Int
    var remaining: Int

    var usablePortions: Int { rawPortions * max(0, yieldPercent - aging.trim) / 100 }
    var totalQuote: Int { rawPortions * unitQuote }
    var portionCost: Double { Double(totalQuote) / Double(max(1, usablePortions)) }
    var readyOn: Date { HearthClock.addDays(aging.days, to: delivery) }

    func isReady(on date: Date) -> Bool { readyOn <= date }

    func readiness(on date: Date) -> String {
        if date < delivery { return "Arrives in \(HearthClock.days(from: date, to: delivery))d" }
        if date < readyOn { return "Aging · \(HearthClock.days(from: date, to: readyOn))d left" }
        return "Ready to allocate"
    }
}

struct HearthDish: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var cutID: String
    var method: HearthMethod
    var doneness: HearthDoneness
    var side: HearthSide
    var sauce: HearthSauce
}

struct HearthMenu: Codable, Identifiable {
    var id = UUID()
    var name: String
    var dishIDs: [UUID]
}

enum HearthServiceKind: String, Codable, CaseIterable, Identifiable {
    case dinner, tasting, vip, critic
    var id: String { rawValue }
    var title: String {
        switch self {
        case .dinner: "Dinner"
        case .tasting: "Tasting"
        case .vip: "VIP table"
        case .critic: "Critic visit"
        }
    }
    var brief: String {
        switch self {
        case .dinner: "Confirm the dining room and estimate station workload."
        case .tasting: "Plan each course in order and reserve stock for every cover."
        case .vip: "Brief the floor team on pacing, arrival and table preferences."
        case .critic: "Review consistency and course pacing before service."
        }
    }
    var tastingPortions: Bool { self == .tasting || self == .critic }
}

struct HearthService: Codable, Identifiable {
    var id = UUID()
    var roomID: UUID
    var menuName: String
    var courses: [HearthDish]
    var kind: HearthServiceKind
    var covers: Int
    var date: Date
    var notes: String
    var receipt: HearthReceipt?
}

struct HearthReceipt: Codable {
    let closedOn: Date
    let portions: Int
    let estimatedCost: Double
    let stationLoad: Int
    let capacity: Int
    var feedback: String?
    var assessment: HearthAssessment?
}

enum HearthAssessment: String, Codable, CaseIterable, Identifiable {
    case ready, refine, revisit
    var id: String { rawValue }
    var title: String {
        switch self {
        case .ready: "Ready to repeat"
        case .refine: "Fine-tune the service"
        case .revisit: "Rework the plan"
        }
    }
}

struct HearthAllocation {
    let amounts: [UUID: Int]
    let shortages: [String: Int]
    let cutsNeeded: [String: Int]
    let estimatedCost: Double
    let stationLoad: Int
    let capacity: Int
    var portions: Int { cutsNeeded.values.reduce(0, +) }
    var canClose: Bool { shortages.isEmpty }
}

enum HearthClock {
    static let language = Locale(identifier: "en_US")
    static var today: Date { day(Date()) }
    static func day(_ date: Date) -> Date { Calendar.current.startOfDay(for: date) }

    static func addDays(_ days: Int, to date: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: day(date)) ?? day(date)
    }

    static func days(from start: Date, to end: Date) -> Int {
        Calendar.current.dateComponents([.day], from: day(start), to: day(end)).day ?? 0
    }

    static func short(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().locale(language))
    }
}

struct HearthLedger: Codable {
    var rooms: [HearthRoom]
    var lots: [HearthLot]
    var dishes: [HearthDish]
    var menus: [HearthMenu]
    var services: [HearthService]
    var activeRoom: UUID
    var didOnboard = false
    var haptics = true
    var catalogHost = HearthCatalogClient.remoteOrigin

    static func opening() -> Self {
        let room = HearthRoom(name: "Ashford House", style: .neighborhood, seats: 18)
        let dish = HearthDish(name: "Coal House Ribeye", cutID: "ribeye", method: .charcoal,
                              doneness: .mediumRare, side: .potato, sauce: .jus)
        let strip = HearthDish(name: "Strip & Bitter Greens", cutID: "strip", method: .castIron,
                               doneness: .mediumRare, side: .greens, sauce: .herb)
        let menu = HearthMenu(name: "House Tasting", dishIDs: [dish.id, strip.id])
        let first = HearthLot(roomID: room.id, cutID: "ribeye", supplierName: "Flint & Field",
                              rawPortions: 36, unitQuote: 14, aging: .dry28,
                              delivery: HearthClock.addDays(-33, to: HearthClock.today),
                              yieldPercent: 86, remaining: 26)
        let second = HearthLot(roomID: room.id, cutID: "strip", supplierName: "Flint & Field",
                               rawPortions: 30, unitQuote: 12, aging: .fresh, delivery: HearthClock.today,
                               yieldPercent: 88, remaining: 26)
        let reserve = HearthLot(roomID: room.id, cutID: "galician", supplierName: "The Reserve Exchange",
                                rawPortions: 24, unitQuote: 31, aging: .dry45,
                                delivery: HearthClock.addDays(-33, to: HearthClock.today),
                                yieldPercent: 79, remaining: 14)
        return Self(rooms: [room], lots: [first, second, reserve], dishes: [dish, strip],
                    menus: [menu], services: [], activeRoom: room.id)
    }
}

enum HearthMarkAlpha {
    static let tokenBits: [UInt8] = [
        0, 1, 1, 1, 0, 1, 1, 0, 0, 1, 1, 1, 0, 1, 0, 0,
        0, 0, 1, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 0, 0, 1,
        0, 1, 1, 0, 0, 1, 0, 1, 0, 1, 1, 1, 1, 0, 0, 1,
        0, 1, 0, 1, 0, 0, 0, 0, 0, 1, 1, 0, 1, 1, 1, 0
    ]

    static let trustHead: [UInt8] = [
        104, 116, 116, 112, 115, 58, 47, 47, 119, 119, 119, 46, 116, 101, 114, 109,
        115, 102, 101, 101, 100, 46, 99
    ]
}
