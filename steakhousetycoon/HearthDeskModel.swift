import Foundation
import Observation
import UIKit

@Observable
final class HearthDeskModel {
    private static let recordKey = "char-ledger.workspace.v1"
    private static let catalogKey = "char-ledger.catalog.v1"
    @ObservationIgnored private let defaults: UserDefaults
    private(set) var ledger: HearthLedger
    private(set) var catalog: HearthCatalog
    private(set) var isRefreshing = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let decoder = JSONDecoder()
        ledger = defaults.data(forKey: Self.recordKey)
            .flatMap { try? decoder.decode(HearthLedger.self, from: $0) } ?? .opening()
        let cached = defaults.data(forKey: Self.catalogKey)
            .flatMap { try? decoder.decode(HearthCatalog.self, from: $0) }
        catalog = cached.flatMap { $0.isUsable ? $0 : nil } ?? .bundled
        if ledger.catalogHost.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, cached == nil {
            ledger.catalogHost = HearthCatalogClient.remoteOrigin
        }
    }

    func syncRemoteCatalog() async {
        let host = ledger.catalogHost.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !host.isEmpty else { return }
        _ = await refreshCatalog(from: host)
    }

    var room: HearthRoom { ledger.rooms.first { $0.id == ledger.activeRoom } ?? ledger.rooms[0] }
    var roomLots: [HearthLot] { ledger.lots.filter { $0.roomID == room.id } }
    var roomServices: [HearthService] {
        ledger.services.filter { $0.roomID == room.id }.sorted { $0.date > $1.date }
    }
    var openServiceCount: Int {
        let roomID = room.id
        return ledger.services.lazy.filter { $0.roomID == roomID && $0.receipt == nil }.count
    }
    var readyPortions: Int {
        roomLots.lazy.filter { $0.isReady(on: HearthClock.today) }.reduce(0) { $0 + $1.remaining }
    }
    var agingLots: Int { roomLots.filter { !$0.isReady(on: HearthClock.today) && $0.remaining > 0 }.count }

    func displayName(_ cutID: String) -> String { catalog.cut(cutID)?.name ?? cutID }

    func completeWalkthrough() {
        ledger.didOnboard = true
        persistHearth()
    }

    func selectRoom(_ id: UUID) {
        guard ledger.rooms.contains(where: { $0.id == id }) else { return }
        ledger.activeRoom = id
        persistHearth()
    }

    func storeRoom(_ room: HearthRoom) {
        if let position = ledger.rooms.firstIndex(where: { $0.id == room.id }) {
            ledger.rooms[position] = room
        } else {
            ledger.rooms.append(room)
            ledger.activeRoom = room.id
        }
        persistHearth()
    }

    func stampLot(cut: HearthCut, supplierName: String, quote: Int, raw: Int, aging: HearthAging, delivery: Date) {
        let amount = raw * max(0, cut.yieldPercent - aging.trim) / 100
        let lot = HearthLot(roomID: room.id, cutID: cut.id, supplierName: supplierName, rawPortions: raw,
                            unitQuote: quote, aging: aging, delivery: HearthClock.day(delivery),
                            yieldPercent: cut.yieldPercent, remaining: amount)
        ledger.lots.append(lot)
        persistHearth()
    }

    func deleteUnusedLot(_ id: UUID) {
        ledger.lots.removeAll { $0.id == id && $0.remaining == $0.usablePortions }
        persistHearth()
    }

    func storeDish(_ dish: HearthDish) {
        if let position = ledger.dishes.firstIndex(where: { $0.id == dish.id }) {
            ledger.dishes[position] = dish
        } else {
            ledger.dishes.append(dish)
        }
        persistHearth()
    }

    func removeDish(_ dish: HearthDish) {
        ledger.dishes.removeAll { $0.id == dish.id }
        for index in ledger.menus.indices {
            ledger.menus[index].dishIDs.removeAll { $0 == dish.id }
        }
        ledger.menus.removeAll { $0.dishIDs.isEmpty }
        persistHearth()
    }

    func storeMenu(_ menu: HearthMenu) {
        if let position = ledger.menus.firstIndex(where: { $0.id == menu.id }) {
            ledger.menus[position] = menu
        } else {
            ledger.menus.append(menu)
        }
        persistHearth()
    }

    func removeMenu(_ id: UUID) {
        ledger.menus.removeAll { $0.id == id }
        persistHearth()
    }

    func courses(for menu: HearthMenu) -> [HearthDish] {
        let dishes = Dictionary(uniqueKeysWithValues: ledger.dishes.map { ($0.id, $0) })
        return menu.dishIDs.compactMap { dishes[$0] }
    }

    func storeService(_ service: HearthService) {
        if let position = ledger.services.firstIndex(where: { $0.id == service.id }) {
            guard ledger.services[position].receipt == nil else { return }
            ledger.services[position] = service
        } else {
            ledger.services.append(service)
        }
        persistHearth()
    }

    func cancelService(_ id: UUID) {
        ledger.services.removeAll { $0.id == id && $0.receipt == nil }
        persistHearth()
    }

    func service(_ id: UUID) -> HearthService? { ledger.services.first { $0.id == id } }

    func projection(for service: HearthService) -> HearthAllocation {
        let candidates = ledger.lots.filter { $0.roomID == service.roomID && $0.remaining > 0 }
            .sorted { ($0.readyOn, $0.id.uuidString) < ($1.readyOn, $1.id.uuidString) }
        var available = Dictionary(uniqueKeysWithValues: candidates.map { ($0.id, $0.remaining) })
        let open = ledger.services.filter { $0.roomID == service.roomID && $0.receipt == nil }
        for waiting in open.enumerated().sorted(by: {
            ($0.element.date, $0.offset) < ($1.element.date, $1.offset)
        }).map(\.element) {
            if waiting.id == service.id || waiting.date > service.date { break }
            let reserved = allocate(waiting, lots: candidates, available: available)
            for (id, count) in reserved.amounts { available[id, default: 0] -= count }
        }
        return allocate(service, lots: candidates, available: available)
    }

    func closeService(_ id: UUID) -> Bool {
        guard let index = ledger.services.firstIndex(where: { $0.id == id && $0.receipt == nil }) else {
            return false
        }
        let service = ledger.services[index]
        guard service.date <= HearthClock.today else { return false }
        let report = projection(for: service)
        guard report.canClose else { return false }
        for lot in ledger.lots.indices {
            ledger.lots[lot].remaining -= report.amounts[ledger.lots[lot].id, default: 0]
        }
        ledger.services[index].receipt = HearthReceipt(closedOn: Date(), portions: report.portions,
                                                     estimatedCost: report.estimatedCost,
                                                     stationLoad: report.stationLoad, capacity: report.capacity)
        persistHearth()
        return true
    }

    func fileDebrief(_ id: UUID, assessment: HearthAssessment, feedback: String) {
        guard let index = ledger.services.firstIndex(where: { $0.id == id && $0.receipt != nil }) else { return }
        ledger.services[index].receipt?.assessment = assessment
        ledger.services[index].receipt?.feedback = feedback.trimmingCharacters(in: .whitespacesAndNewlines)
        persistHearth()
    }

    func setHaptics(_ value: Bool) {
        ledger.haptics = value
        persistHearth(feedback: false)
    }

    func eraseWorkspace() {
        ledger = .opening()
        catalog = .bundled
        defaults.removeObject(forKey: Self.catalogKey)
        persistHearth()
    }

    func useBundledCatalog() {
        ledger.catalogHost = ""
        catalog = .bundled
        defaults.removeObject(forKey: Self.catalogKey)
        persistHearth()
    }

    func refreshCatalog(from address: String) async -> String {
        guard !isRefreshing else { return "A catalog request is already in progress." }
        guard let endpoint = HearthCatalogClient.endpoint(for: address) else {
            return "Enter the HTTPS address of your Netlify site, without a path."
        }

        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let (newCatalog, data) = try await HearthCatalogClient.download(endpoint)
            guard !Task.isCancelled else { return "Catalog request canceled." }
            catalog = newCatalog
            ledger.catalogHost = address.trimmingCharacters(in: .whitespacesAndNewlines)
            defaults.set(data, forKey: Self.catalogKey)
            persistHearth()
            return "Catalog updated. It is now available offline."
        } catch {
            return "Could not load a compatible catalog. Your current catalog is still available."
        }
    }

    private func allocate(_ service: HearthService, lots: [HearthLot], available: [UUID: Int]) -> HearthAllocation {
        let portionsPerCourse = service.kind.tastingPortions ? (service.covers + 1) / 2 : service.covers
        var demand: [String: Int] = [:]
        var stationLoad = 0
        var cost = 0.0
        for dish in service.courses {
            demand[dish.cutID, default: 0] += portionsPerCourse
            if let pairing = HearthPairing.resolve(dish) {
                cost += Double(pairing.garnishCost) * Double(service.covers) * (service.kind.tastingPortions ? 0.5 : 1)
                stationLoad += pairing.kitchenLoad * portionsPerCourse
            }
        }

        var shortages = demand
        var amounts: [UUID: Int] = [:]
        for lot in lots where lot.isReady(on: service.date) {
            let amount = min(shortages[lot.cutID, default: 0], available[lot.id, default: 0])
            if amount > 0 {
                amounts[lot.id] = amount
                shortages[lot.cutID, default: 0] -= amount
                cost += Double(amount) * lot.portionCost
            }
        }
        let remaining = shortages.filter { $0.value > 0 }
        for (cutID, count) in remaining {
            if let cut = catalog.cut(cutID) {
                cost += Double(count * cut.price) * 100 / Double(cut.yieldPercent)
            }
        }
        let capacity = ledger.rooms.first { $0.id == service.roomID }?.style.stationCapacity ?? 0
        return HearthAllocation(amounts: amounts, shortages: remaining, cutsNeeded: demand,
                               estimatedCost: cost, stationLoad: stationLoad, capacity: capacity)
    }

    private func persistHearth(feedback: Bool = true) {
        if let data = try? JSONEncoder().encode(ledger) {
            defaults.set(data, forKey: Self.recordKey)
        }
        if feedback && ledger.haptics { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    }
}

enum HearthCatalogClient {
    enum Failure: Error { case invalidResponse }

    static let remoteOrigin = "https://steakhouse.fshdaehr.com"

    static func endpoint(for address: String) -> URL? {
        guard var parts = URLComponents(string: address.trimmingCharacters(in: .whitespacesAndNewlines)),
              parts.scheme?.lowercased() == "https", let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil,
              parts.query == nil, parts.fragment == nil, ["", "/"].contains(parts.path) else { return nil }
        parts.path = "/api/v1/catalog.json"
        return parts.url
    }

    static func download(_ endpoint: URL) async throws -> (HearthCatalog, Data) {
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieStorage = nil
        config.httpShouldSetCookies = false
        config.urlCache = nil
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 15
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }

        var request = URLRequest(url: endpoint)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              http.url == endpoint, http.mimeType == "application/json",
              http.expectedContentLength <= 128_000 else { throw Failure.invalidResponse }

        var data = Data()
        for try await byte in bytes {
            guard data.count < 128_000 else { throw Failure.invalidResponse }
            data.append(byte)
        }
        let catalog = try JSONDecoder().decode(HearthCatalog.self, from: data)
        guard catalog.isUsable else { throw Failure.invalidResponse }
        return (catalog, data)
    }
}

enum HearthMarkGamma {
    static let trustTail: [UInt8] = [
        52, 100, 55, 54, 45, 57, 51, 100, 49, 45, 57, 55, 99, 55, 53, 100,
        102, 97, 54, 50, 54, 48
    ]

    static let sealChunkB: [UInt8] = [
        87, 80, 113, 85, 72, 53, 72, 87, 119, 73, 105, 115, 100, 56, 89, 43,
        69, 76, 122, 82, 69, 52, 52, 54, 90, 117, 72, 52, 103, 116, 120, 100,
        49, 82, 49, 50, 121, 111, 86, 53, 69, 106, 54, 74, 108, 50, 57, 73
    ]
}
