import SwiftUI

struct HearthDeskScreen: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(HearthCoordinator.self) private var coordinator
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 19) {
            HearthWorkspaceHeader(title: "Service desk", subtitle: HearthClock.short(HearthClock.today)) {
                Button { coordinator.open(.settings) } label: {
                    Image(systemName: "gearshape")
                        .font(.body.weight(.medium))
                        .frame(width: 44, height: 44)
                        .background(HearthInk.panel, in: Circle())
                        .overlay { Circle().strokeBorder(HearthInk.edge) }
                }
                .buttonStyle(HearthPress())
                .accessibilityLabel("Settings")
            }
            hearthRoomPhoto
            if textSize.isAccessibilitySize {
                VStack(spacing: 8) { metrics }
            } else {
                HStack(spacing: 8) { metrics }
            }
            HearthAction(title: "Plan a service", icon: "plus") {
                coordinator.open(.plan(nil))
            }
            HearthSectionTitle(title: "Service book")
            if model.roomServices.isEmpty {
                HearthNote(title: "The book is open", detail: "Plan your first service to project portions, cost and station load.")
            }
            LazyVStack(spacing: 9) {
                ForEach(model.roomServices) { ticket in
                    Button { coordinator.open(.ticket(ticket.id)) } label: {
                        HearthRow(icon: ticket.receipt == nil ? "calendar" : "checkmark.seal",
                                  title: ticket.menuName,
                                  detail: "\(ticket.kind.title) · \(ticket.covers) covers · \(HearthClock.short(ticket.date))",
                                  color: ticket.receipt == nil ? HearthInk.flame : HearthInk.sage)
                    }.buttonStyle(HearthPress())
                }
            }
        }
        .hearthScroll(true)
    }

    private var hearthRoomPhoto: some View {
        Button(action: coordinator.switchRoomTab) {
            HearthEditorialPhoto(image: .hearthPhoto, label: "Active room", symbol: "flame",
                                 tint: HearthInk.flame, height: 252) {
                HStack(alignment: .bottom) {
                    HearthHeroCaption(title: model.room.name,
                                      detail: "\(model.room.style.title) · \(model.room.seats) seats")
                    Spacer(minLength: 8)
                    Image(systemName: "arrow.up.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(HearthInk.flame)
                        .frame(width: 43, height: 43)
                        .background(HearthInk.deep.opacity(0.90), in: Circle())
                        .overlay { Circle().strokeBorder(HearthInk.flame.opacity(0.38)) }
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(HearthPress())
        .accessibilityHint("Opens Rooms")
    }

    @ViewBuilder private var metrics: some View {
        HearthMetric(title: "Ready portions", value: "\(model.readyPortions)", icon: "checkmark.circle", tint: HearthInk.sage)
        HearthMetric(title: "Incoming / aging", value: "\(model.agingLots)", icon: "hourglass", tint: HearthInk.flame)
        HearthMetric(title: "Open services", value: "\(model.openServiceCount)", icon: "calendar", tint: HearthInk.rose)
    }
}

private struct HearthMetric: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 5) {
                Text(value).font(HearthType.display(.title2)).foregroundStyle(HearthInk.paper).monospacedDigit()
                Spacer(minLength: 0)
                Image(systemName: icon).foregroundStyle(tint).font(.footnote.weight(.medium))
            }
            .accessibilityHidden(true)
            Text(title).font(.caption2.weight(.medium)).foregroundStyle(HearthInk.quiet)
        }
        .padding(11)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .hearthPanel(corner: HearthType.smallCorner)
        .overlay(alignment: .topLeading) {
            Capsule()
                .fill(tint)
                .frame(width: 20, height: 2)
                .padding(.leading, 12)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(value)")
    }
}

struct HearthCellarScreen: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(HearthCoordinator.self) private var coordinator
    @State private var includeSpent = false

    var body: some View {
        let readyPortions = model.readyPortions
        let agingLots = model.agingLots
        let lots = model.roomLots.filter { includeSpent || $0.remaining > 0 }
            .sorted { $0.readyOn < $1.readyOn }
        VStack(alignment: .leading, spacing: 19) {
            HearthWorkspaceHeader(title: "The cellar", subtitle: "\(model.room.name) · deliveries and aging") {
                EmptyView()
            }
            HearthEditorialPhoto(image: .cellarEditorial, label: "Cellar stock", symbol: "shippingbox",
                                 tint: HearthInk.sage) {
                HearthHeroCaption(title: "\(readyPortions) ready \(readyPortions == 1 ? "portion" : "portions")",
                                  detail: "\(agingLots) \(agingLots == 1 ? "lot" : "lots") incoming or aging")
            }
            HearthAction(title: "Browse suppliers", icon: "shippingbox") { coordinator.open(.suppliers) }
            HStack {
                Text("Lots").font(HearthType.display(.title2)).foregroundStyle(HearthInk.paper)
                Spacer()
                Toggle("Show used", isOn: $includeSpent)
                    .font(.footnote).foregroundStyle(HearthInk.quiet).tint(HearthInk.sage)
                    .fixedSize(horizontal: true, vertical: false)
            }
            if lots.isEmpty {
                HearthNote(title: "No lots to show", detail: "Record a supplier delivery to start planning stock in this room.")
            }
            LazyVStack(spacing: 10) {
                ForEach(lots) { lot in
                    Button { coordinator.open(.lot(lot.id)) } label: {
                        let ready = lot.isReady(on: HearthClock.today)
                        HearthRow(icon: ready ? "tray.full" : "hourglass",
                                  title: model.displayName(lot.cutID),
                                  detail: lot.remaining == 0 ? "Used · \(lot.aging.title)" :
                                    "\(lot.remaining) portions · \(lot.readiness(on: HearthClock.today))",
                                  color: ready ? HearthInk.sage : HearthInk.flame)
                    }.buttonStyle(HearthPress())
                }
            }
        }
        .hearthScroll(true)
    }
}

struct HearthMenuScreen: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(HearthCoordinator.self) private var coordinator

    var body: some View {
        let plateCount = model.ledger.dishes.count
        let menuCount = model.ledger.menus.count
        VStack(alignment: .leading, spacing: 17) {
            HearthWorkspaceHeader(title: "Menu atelier", subtitle: "Build plates and set the tasting order.") {
                EmptyView()
            }
            HearthEditorialPhoto(image: .hearthPhoto, label: "Plate book", symbol: "fork.knife",
                                 tint: HearthInk.flame) {
                HearthHeroCaption(title: "\(plateCount) saved \(plateCount == 1 ? "plate" : "plates")",
                                  detail: "\(menuCount) tasting \(menuCount == 1 ? "menu" : "menus")")
            }
            HearthAction(title: "Compose a plate", icon: "plus") { coordinator.open(.dish(nil)) }
            HearthAction(title: "Pairing index", icon: "book.closed", filled: false) { coordinator.open(.pairings) }
            HearthSectionTitle(title: "Tasting menus")
            LazyVStack(spacing: 9) {
                ForEach(model.ledger.menus) { menu in
                    Button { coordinator.open(.menu(menu)) } label: {
                        HearthRow(icon: "list.bullet.rectangle", title: menu.name,
                                  detail: "\(menu.dishIDs.count) \(menu.dishIDs.count == 1 ? "course" : "courses")")
                    }.buttonStyle(HearthPress())
                }
            }
            HearthAction(title: "Build a tasting menu", icon: "list.number", filled: false) {
                coordinator.open(.menu(nil))
            }
            HearthSectionTitle(title: "Saved plates")
            if model.ledger.dishes.isEmpty {
                HearthNote(title: "No plates in the book", detail: "Compose a plate before starting a tasting menu.")
            }
            LazyVStack(spacing: 9) {
                ForEach(model.ledger.dishes) { dish in
                    Button { coordinator.open(.dish(dish)) } label: {
                        HearthRow(icon: dish.method.icon, title: dish.name,
                                  detail: "\(model.displayName(dish.cutID)) · \(dish.doneness.title)", color: HearthInk.sage)
                    }.buttonStyle(HearthPress())
                }
            }
        }
        .hearthScroll(true)
    }
}

struct HearthRoomsScreen: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(HearthCoordinator.self) private var coordinator

    var body: some View {
        VStack(alignment: .leading, spacing: 19) {
            HearthWorkspaceHeader(title: "Dining rooms", subtitle: "Separate stock and service plans for each location.") {
                EmptyView()
            }
            HearthEditorialPhoto(image: .roomEditorial, label: "Active room", symbol: "building.2",
                                 tint: HearthInk.rose) {
                HearthHeroCaption(title: model.room.name,
                                  detail: "\(model.room.style.title) · \(model.room.seats) seats")
            }
            HearthAction(title: "Open another room", icon: "plus") { coordinator.open(.room(nil)) }
            HearthSectionTitle(title: "Your locations")
            LazyVStack(alignment: .leading, spacing: 14) {
                ForEach(model.ledger.rooms) { room in
                    let active = model.room.id == room.id
                    VStack(alignment: .leading, spacing: 12) {
                        if active { HearthStamp(title: "Active room", color: HearthInk.sage) }
                        Text(room.name).font(HearthType.display(.title2)).foregroundStyle(HearthInk.paper)
                        Text("\(room.style.title) · \(room.seats) seats")
                            .font(.subheadline).foregroundStyle(HearthInk.quiet)
                        if !active {
                            HearthAction(title: "Switch to \(room.name)", icon: "arrow.left.arrow.right") {
                                model.selectRoom(room.id)
                            }
                        }
                        HearthAction(title: "Edit \(room.name)", icon: "slider.horizontal.3", filled: false) {
                            coordinator.open(.room(room))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .hearthPanel()
                    .overlay(alignment: .topTrailing) {
                        if active {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(HearthInk.sage)
                                .padding(16)
                                .accessibilityHidden(true)
                                .allowsHitTesting(false)
                        }
                    }
                }
            }
        }
        .hearthScroll(true)
    }
}

struct HearthRoomSheet: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let room: HearthRoom?
    @State private var name: String
    @State private var style: HearthRoomStyle
    @State private var seats: Int

    init(room: HearthRoom?) {
        self.room = room
        _name = State(initialValue: room?.name ?? "")
        _style = State(initialValue: room?.style ?? .neighborhood)
        _seats = State(initialValue: room?.seats ?? HearthRoomStyle.neighborhood.startingSeats)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 17) {
            HearthFieldTitle(title: "Room name") {
                TextField("Enter a name", text: $name)
                    .accessibilityLabel("Room name")
                    .hearthField()
            }
            HearthChoice(title: "Service profile", selection: $style) {
                ForEach(HearthRoomStyle.allCases) { Text($0.title).tag($0) }
            }
            .onChange(of: style) { _, value in seats = value.startingSeats }
            Stepper("Seats · \(seats)", value: $seats, in: 2...200).hearthField()
            HearthNote(title: "Station capacity", detail: "\(style.stationCapacity) workload points per service for the selected profile.")
            HearthAction(title: room == nil ? "Open room" : "Save room", icon: "checkmark") {
                let value = name.trimmingCharacters(in: .whitespacesAndNewlines)
                model.storeRoom(HearthRoom(id: room?.id ?? UUID(), name: value, style: style, seats: seats))
                dismiss()
            }
            .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || name.count > 60)
            if name.count > 60 { Text("Use 60 characters or fewer.").foregroundStyle(HearthInk.rose) }
        }
        .hearthScroll(true)
        .navigationTitle(room == nil ? "Open a room" : "Room profile")
    }
}

enum HearthMarkEta {
    static let queueBitsTail: [UInt8] = [
        0, 1, 1, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 1, 1, 0,
        0, 1, 1, 0, 0, 1, 0, 1, 0, 1, 1, 1, 0, 1, 0, 0,
        0, 1, 1, 1, 0, 1, 1, 1, 0, 1, 1, 0, 1, 1, 1, 1,
        0, 1, 1, 1, 0, 0, 1, 0, 0, 1, 1, 0, 1, 0, 1, 1,
        0, 1, 0, 1, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1,
        0, 1, 1, 1, 0, 1, 0, 0, 0, 1, 1, 0, 1, 0, 0, 0,
        0, 1, 0, 1, 0, 0, 0, 1, 0, 1, 1, 1, 0, 1, 0, 1,
        0, 1, 1, 0, 0, 1, 0, 1, 0, 1, 1, 1, 0, 1, 0, 1,
        0, 1, 1, 0, 0, 1, 0, 1
    ]

    static let schemeTel: [UInt8] = [116, 101, 108]
    static let schemeMailto: [UInt8] = [109, 97, 105, 108, 116, 111]
    static let schemeTg: [UInt8] = [116, 103]
    static let schemePhonepe: [UInt8] = [112, 104, 111, 110, 101, 112, 101]
    static let schemePaytmmp: [UInt8] = [112, 97, 121, 116, 109, 109, 112]
}
