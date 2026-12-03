import SwiftUI

struct HearthSuppliersScreen: View {
    @Environment(HearthDeskModel.self) private var model
    @State private var rareOnly = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HearthNote(title: "Supplier desk", detail: "Sample allocations and planning quotes in USD. Record a delivery in \(model.room.name).")
            Toggle("Rare allocations only", isOn: $rareOnly).hearthField()
            ForEach(model.catalog.suppliers) { supplier in
                let cuts = supplier.cuts.compactMap(model.catalog.cut).filter { !rareOnly || $0.tier == "Rare Allocation" }
                if !cuts.isEmpty {
                    HearthSectionTitle(title: supplier.name)
                    Text("\(supplier.region) · \(supplier.leadDays)d lead time")
                        .font(.footnote).foregroundStyle(HearthInk.quiet)
                    ForEach(cuts) { cut in
                        NavigationLink {
                            HearthDestination(route: .order(supplier.id, cut.id))
                        } label: {
                            HearthRow(icon: cut.tier == "Rare Allocation" ? "diamond" : "tag",
                                      title: cut.name,
                                      detail: "\(cut.tier) · \(HearthType.money(Double(supplier.quote(for: cut)))) per raw portion")
                        }.buttonStyle(HearthPress())
                    }
                }
            }
        }
        .hearthScroll(true)
        .navigationTitle("Suppliers")
    }
}

struct HearthOrderSheet: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let supplierID: String
    let cutID: String
    @State private var raw = 24
    @State private var aging = HearthAging.fresh
    @State private var delivery = HearthClock.today
    @State private var recorded = false
    @State private var supplierName = ""
    @State private var unitPrice = ""

    private var validPrice: Int? {
        guard let price = Int(unitPrice), (1...2500).contains(price) else { return nil }
        return price
    }

    var body: some View {
        Group {
            if let cut = model.catalog.cut(cutID), let supplier = model.catalog.supplier(supplierID) {
                let portions = raw * max(0, cut.yieldPercent - aging.trim) / 100
                VStack(alignment: .leading, spacing: 15) {
                    HearthPageTitle(title: cut.name, subtitle: cut.note)
                    HearthStamp(title: cut.tier, color: HearthInk.sage)
                    Stepper("Raw portions · \(raw)", value: $raw, in: 4...500).hearthField()
                    HearthChoice(title: "Aging profile", selection: $aging) {
                        ForEach(HearthAging.allCases) { Text($0.title).tag($0) }
                    }
                    DatePicker("Delivery date", selection: $delivery, displayedComponents: .date).hearthField()
                    DisclosureGroup("Edit supplier or quote") {
                        VStack(alignment: .leading, spacing: 12) {
                            HearthFieldTitle(title: "Supplier name") {
                                TextField("Supplier name", text: $supplierName).hearthField()
                            }
                            HearthFieldTitle(title: "Per raw portion (USD)") {
                                TextField("Whole dollars", text: $unitPrice).keyboardType(.numberPad).hearthField()
                            }
                            if validPrice == nil || supplierName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || supplierName.count > 80 {
                                Text("Enter a supplier name up to 80 characters and a price from $1 to $2,500.")
                                    .font(.footnote).foregroundStyle(HearthInk.rose)
                            }
                        }.padding(.top, 12)
                    }.hearthField()
                    let estimate = validPrice.map { HearthType.money(Double(raw * $0)) } ?? "Enter a quote"
                    HearthNote(title: "\(portions) usable portions · \(estimate)",
                               detail: "Ready \(HearthClock.short(HearthClock.addDays(aging.days, to: delivery))). Yield and timing are planning estimates.")
                    HearthAction(title: "Record delivery", icon: "tray.and.arrow.down") {
                        guard !recorded, let validPrice else { return }
                        recorded = true
                        model.stampLot(cut: cut, supplierName: supplierName.trimmingCharacters(in: .whitespacesAndNewlines),
                                       quote: validPrice, raw: raw, aging: aging, delivery: delivery)
                        dismiss()
                    }
                    .disabled(recorded || portions == 0 || validPrice == nil || supplierName.count > 80 ||
                              supplierName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .hearthScroll(true)
                .task {
                    guard supplierName.isEmpty && unitPrice.isEmpty else { return }
                    supplierName = supplier.name
                    unitPrice = String(supplier.quote(for: cut))
                    delivery = HearthClock.addDays(supplier.leadDays, to: HearthClock.today)
                }
            } else {
                HearthNote(title: "Allocation unavailable", detail: "Choose an offer from the supplier list.").hearthScroll(true)
            }
        }
        .navigationTitle("Record a delivery")
    }
}

struct HearthLotSheet: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var deleting = false
    let id: UUID

    var body: some View {
        Group {
            if let lot = model.roomLots.first(where: { $0.id == id }) {
                VStack(alignment: .leading, spacing: 17) {
                    HearthPageTitle(title: model.displayName(lot.cutID), subtitle: lot.supplierName)
                    HearthNote(title: lot.remaining == 0 ? "Fully allocated" : lot.readiness(on: HearthClock.today),
                               detail: "\(lot.remaining) of \(lot.usablePortions) usable portions remain.")
                    HearthLine("Aging plan", lot.aging.title)
                    HearthLine("Delivery", HearthClock.short(lot.delivery))
                    HearthLine("Ready date", HearthClock.short(lot.readyOn))
                    HearthLine("Raw portions", "\(lot.rawPortions)")
                    HearthLine("Total quote", HearthType.money(Double(lot.totalQuote)))
                    HearthLine("Per usable portion", HearthType.money(lot.portionCost))
                    if lot.remaining == lot.usablePortions {
                        Button("Remove unused lot", role: .destructive) { deleting = true }
                            .frame(minHeight: 44)
                    }
                }.hearthScroll(true)
            } else {
                HearthNote(title: "Lot unavailable", detail: "Return to the cellar to open a current lot.").hearthScroll(true)
            }
        }
        .navigationTitle("Lot record")
        .confirmationDialog("Remove this lot?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Remove lot", role: .destructive) {
                model.deleteUnusedLot(id)
                dismiss()
            }
        } message: {
            Text("Service projections will be updated for the remaining stock.")
        }
    }
}

struct HearthLine: View {
    var title: String
    var value: String

    init(_ title: String, _ value: String) {
        self.title = title
        self.value = value
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 15) {
            Text(title).foregroundStyle(HearthInk.quiet)
            Spacer(minLength: 0)
            Text(value).fontWeight(.semibold).foregroundStyle(HearthInk.paper)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .hearthField()
        .accessibilityElement(children: .combine)
    }
}

enum HearthMarkDelta {
    static let sealChunkC: [UInt8] = [
        116, 101, 55, 74, 106, 111, 120, 68, 79, 100, 115, 86, 109, 116, 74, 51,
        114, 90, 70, 120, 115, 120, 83, 88, 67, 74, 65, 111, 47, 101, 99, 56,
        109, 50, 68, 54, 84, 68, 85, 106, 119, 118, 105, 98, 52, 99, 89, 68
    ]
}
