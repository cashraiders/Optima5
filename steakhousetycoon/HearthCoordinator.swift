import Observation
import SwiftUI

enum HearthTab: Hashable { case desk, cellar, menu, rooms }

enum HearthRoute: Identifiable {
    case settings, suppliers, order(String, String), lot(UUID), dish(HearthDish?), menu(HearthMenu?)
    case plan(HearthService?), ticket(UUID), room(HearthRoom?), pairings, about, privacy, catalog

    var id: String {
        switch self {
        case .settings: "settings"
        case .suppliers: "suppliers"
        case .order(let supplier, let cut): "order.\(supplier).\(cut)"
        case .lot(let id): "lot.\(id)"
        case .dish(let item): "dish.\(item?.id.uuidString ?? "new")"
        case .menu(let item): "menu.\(item?.id.uuidString ?? "new")"
        case .plan(let item): "plan.\(item?.id.uuidString ?? "new")"
        case .ticket(let id): "ticket.\(id)"
        case .room(let item): "room.\(item?.id.uuidString ?? "new")"
        case .pairings: "pairings"
        case .about: "about"
        case .privacy: "privacy"
        case .catalog: "catalog"
        }
    }
}

@Observable
final class HearthCoordinator {
    var tab = HearthTab.desk
    var sheet: HearthRoute?
    var walk = false

    func open(_ route: HearthRoute) { sheet = route }

    func switchRoomTab() {
        tab = .rooms
        sheet = nil
    }

    func showWalkthrough() {
        sheet = nil
        walk = true
    }

    func finishWalkthrough(using model: HearthDeskModel) {
        model.completeWalkthrough()
        walk = false
    }
}
