import SwiftUI

struct ContentView: View {
    @State private var model = HearthDeskModel()
    @State private var coordinator = HearthCoordinator()

    var body: some View {
        @Bindable var route = coordinator
        Group {
            if coordinator.walk {
                HearthWalkthrough { coordinator.finishWalkthrough(using: model) }
                    .transition(.opacity)
            } else {
                TabView(selection: $route.tab) {
                    HearthDeskScreen()
                        .tabItem { Label("Desk", systemImage: "list.bullet.clipboard") }.tag(HearthTab.desk)
                    HearthCellarScreen()
                        .tabItem { Label("Cellar", systemImage: "shippingbox") }.tag(HearthTab.cellar)
                    HearthMenuScreen()
                        .tabItem { Label("Menu", systemImage: "fork.knife") }.tag(HearthTab.menu)
                    HearthRoomsScreen()
                        .tabItem { Label("Rooms", systemImage: "building.2") }.tag(HearthTab.rooms)
                }
                .toolbarBackground(HearthInk.deep, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)
                .sheet(item: $route.sheet) { item in
                    NavigationStack {
                        HearthDestination(route: item)
                            .toolbar {
                                ToolbarItem(placement: .cancellationAction) {
                                    Button("Close") { coordinator.sheet = nil }
                                }
                            }
                    }
                    .presentationBackground(HearthInk.night)
                }
            }
        }
        .environment(\.locale, HearthClock.language)
        .environment(model)
        .environment(coordinator)
        .onAppear {
            if !model.ledger.didOnboard {
                coordinator.walk = true
            }
        }
        .task {
            await model.syncRemoteCatalog()
        }
    }
}

struct HearthDestination: View {
    let route: HearthRoute

    var body: some View {
        Group {
            switch route {
            case .settings: HearthSettingsScreen()
            case .suppliers: HearthSuppliersScreen()
            case let .order(supplier, cut): HearthOrderSheet(supplierID: supplier, cutID: cut)
            case let .lot(id): HearthLotSheet(id: id)
            case let .dish(dish): HearthDishSheet(dish: dish)
            case let .menu(menu): HearthMenuSheet(menu: menu)
            case let .plan(plan): HearthPlanSheet(service: plan)
            case let .ticket(id): HearthTicketSheet(id: id)
            case let .room(room): HearthRoomSheet(room: room)
            case .pairings: HearthPairingSheet()
            case .about: HearthAboutScreen()
            case .privacy: HearthPrivacyScreen()
            case .catalog: HearthCatalogScreen()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(HearthInk.deep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}
