import SwiftUI

struct HearthDishSheet: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var draft: HearthDish
    @State private var confirmingDelete = false
    private let existing: Bool

    init(dish: HearthDish?) {
        existing = dish != nil
        _draft = State(initialValue: dish ?? HearthDish(name: "", cutID: "ribeye", method: .charcoal,
                                                        doneness: .mediumRare, side: .potato, sauce: .jus))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HearthFieldTitle(title: "Plate name") {
                TextField("Enter a name", text: $draft.name).accessibilityLabel("Plate name").hearthField()
            }
            HearthChoice(title: "Cut", selection: $draft.cutID) {
                ForEach(model.catalog.cuts) { Text($0.name).tag($0.id) }
            }.onChange(of: draft.cutID) { _, value in
                if let cut = model.catalog.cut(value) {
                    draft.method = cut.method
                    draft.doneness = cut.doneness
                }
            }
            if let cut = model.catalog.cut(draft.cutID) {
                Text(cut.note).font(.footnote).foregroundStyle(HearthInk.quiet)
            }
            HearthChoice(title: "Technique", selection: $draft.method) {
                ForEach(HearthMethod.allCases) { Text($0.title).tag($0) }
            }
            HearthChoice(title: "Doneness", selection: $draft.doneness) {
                ForEach(HearthDoneness.allCases) { Text($0.title).tag($0) }
            }
            HearthChoice(title: "Side", selection: $draft.side) {
                ForEach(HearthSide.allCases) { Text($0.title).tag($0) }
            }
            HearthChoice(title: "Sauce", selection: $draft.sauce) {
                ForEach(HearthSauce.allCases) { Text($0.title).tag($0) }
            }

            if let pairing = HearthPairing.resolve(draft) {
                HearthNote(title: pairing.balance, detail: pairing.note)
            }
            HearthAction(title: "Save plate", icon: "checkmark") {
                draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                model.storeDish(draft)
                dismiss()
            }
            .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || draft.name.count > 70)
            if draft.name.count > 70 { Text("Use 70 characters or fewer.").foregroundStyle(HearthInk.rose) }
            if existing {
                Button("Delete plate", role: .destructive) { confirmingDelete = true }
                    .frame(minHeight: 44)
            }
        }
        .hearthScroll(true)
        .navigationTitle(existing ? "Edit plate" : "Compose a plate")
        .confirmationDialog("Delete this plate?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete plate", role: .destructive) {
                model.removeDish(draft)
                dismiss()
            }
        } message: {
            Text("This also removes the plate from tasting menus. Saved service tickets keep their original courses.")
        }
    }
}

struct HearthMenuSheet: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var draft: HearthMenu
    @State private var confirmingDelete = false
    private let existing: Bool

    init(menu: HearthMenu?) {
        existing = menu != nil
        _draft = State(initialValue: menu ?? HearthMenu(name: "", dishIDs: []))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HearthFieldTitle(title: "Menu name") {
                TextField("Enter a name", text: $draft.name).accessibilityLabel("Menu name").hearthField()
            }
            HearthSectionTitle(title: "Course order")
            if draft.dishIDs.isEmpty {
                HearthNote(title: "Add the first course", detail: "Choose from saved plates below. A menu can hold up to five courses.")
            }
            ForEach(Array(draft.dishIDs.enumerated()), id: \.element) { index, id in
                if let dish = model.ledger.dishes.first(where: { $0.id == id }) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(index + 1). \(dish.name)").font(.headline)
                        HStack(spacing: 17) {
                            if index > 0 {
                                courseButton("Move up", icon: "arrow.up") { draft.dishIDs.swapAt(index, index - 1) }
                            }
                            if index + 1 < draft.dishIDs.count {
                                courseButton("Move down", icon: "arrow.down") { draft.dishIDs.swapAt(index, index + 1) }
                            }
                            courseButton("Remove", icon: "minus.circle") { draft.dishIDs.removeAll { $0 == id } }
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).hearthField()
                }
            }
            if draft.dishIDs.count < 5 {
                HearthSectionTitle(title: "Add a saved plate")
                if model.ledger.dishes.isEmpty {
                    NavigationLink("Compose your first plate") { HearthDestination(route: .dish(nil)) }
                        .frame(minHeight: 44)
                } else if model.ledger.dishes.allSatisfy({ draft.dishIDs.contains($0.id) }) {
                    Text("All saved plates are in this menu.").font(.footnote).foregroundStyle(HearthInk.quiet)
                }
                ForEach(model.ledger.dishes.filter { !draft.dishIDs.contains($0.id) }) { dish in
                    HearthAction(title: dish.name, icon: "plus", filled: false) { draft.dishIDs.append(dish.id) }
                }
            }
            HearthAction(title: "Save tasting menu", icon: "checkmark") {
                draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                model.storeMenu(draft)
                dismiss()
            }
            .disabled(draft.dishIDs.isEmpty || draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || draft.name.count > 70)
            if draft.name.count > 70 { Text("Use 70 characters or fewer.").foregroundStyle(HearthInk.rose) }
            if existing {
                Button("Delete tasting menu", role: .destructive) { confirmingDelete = true }
                    .frame(minHeight: 44)
            }
        }
        .hearthScroll(true)
        .navigationTitle(existing ? "Edit tasting menu" : "Build a tasting menu")
        .confirmationDialog("Delete this menu?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete tasting menu", role: .destructive) {
                model.removeMenu(draft.id)
                dismiss()
            }
        } message: {
            Text("Existing service tickets will keep their saved courses.")
        }
    }

    private func courseButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.footnote).frame(minHeight: 44)
        }
        .accessibilityLabel(title)
    }
}

struct HearthPairingSheet: View {
    @Environment(HearthDeskModel.self) private var model
    @State private var cutID = "ribeye"
    @State private var method = HearthMethod.charcoal

    var body: some View {
        let pairings = HearthPairing.entries(for: cutID, method: method)
        VStack(alignment: .leading, spacing: 15) {
            HearthPageTitle(title: "Pairing index", subtitle: "Explore 768 combinations across 12 cuts and four techniques.")
            HearthChoice(title: "Cut", selection: $cutID) {
                ForEach(model.catalog.cuts) { Text($0.name).tag($0.id) }
            }
            HearthChoice(title: "Technique", selection: $method) {
                ForEach(HearthMethod.allCases) { Text($0.title).tag($0) }
            }
            LazyVStack(alignment: .leading, spacing: 11) {
                ForEach(pairings) { pairing in
                    HearthNote(title: "\(pairing.side.title) + \(pairing.sauce.title)",
                               detail: "\(pairing.balance) · \(pairing.note)")
                }
            }
        }
        .hearthScroll(true)
        .navigationTitle("Pairings")
    }
}

enum HearthMarkEpsilon {
    static let sealChunkD: [UInt8] = [
        82, 113, 87, 101, 115, 73, 107, 77, 108, 107, 107, 98, 86, 54, 116, 47,
        82, 90, 84, 66, 107, 100, 65, 50, 76, 116, 111, 55, 48, 83, 52, 88,
        113, 102, 97, 54, 79, 67, 105, 74, 107, 70, 100, 119, 108, 81, 61, 61
    ]
}
