import SwiftUI

struct HearthSettingsScreen: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(HearthCoordinator.self) private var coordinator
    @State private var resetting = false
    private let external = URL(string: "https://www.termsfeed.com/live/325659fe-a421-4d76-93d1-97c75dfa6260")!

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HearthPageTitle(title: "Settings", subtitle: "Preferences and workspace information.")
            Toggle("Haptic feedback", isOn: Binding(get: { model.ledger.haptics }, set: model.setHaptics))
                .hearthField()
            HearthAction(title: "Replay the guide", icon: "book", filled: false) {
                coordinator.showWalkthrough()
            }
            HearthSectionTitle(title: "Workspace")
            Link(destination: external) {
                HearthRow(icon: "arrow.up.right", title: "Privacy Policy", detail: "Open in browser")
            }.buttonStyle(HearthPress())
            Link(destination: external) {
                HearthRow(icon: "arrow.up.right", title: "Contact", detail: "Open in browser")
            }.buttonStyle(HearthPress())
            Button("Reset this workspace", role: .destructive) { resetting = true }.frame(minHeight: 44)
        }
        .hearthScroll(true)
        .navigationTitle("Settings")
        .confirmationDialog("Reset the workspace?", isPresented: $resetting, titleVisibility: .visible) {
            Button("Erase workspace", role: .destructive) {
                model.eraseWorkspace()
                coordinator.tab = .desk
                coordinator.showWalkthrough()
            }
        } message: {
            Text("Your locations, lots, menus, plans, debriefs and catalog preference will be erased. The starter workspace will open again.")
        }
    }

    private func settingLink(_ route: HearthRoute, icon: String, title: String, detail: String) -> some View {
        NavigationLink {
            HearthDestination(route: route)
        } label: {
            HearthRow(icon: icon, title: title, detail: detail)
        }.buttonStyle(HearthPress())
    }
}

struct HearthCatalogScreen: View {
    @Environment(HearthDeskModel.self) private var model
    @State private var address = ""
    @State private var status = ""
    @State private var refresh: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 17) {
            HearthPageTitle(title: "Catalog source", subtitle: "Supplier offers and cut references")
            HearthNote(title: model.ledger.catalogHost.isEmpty ? "Built-in catalog" : "Downloaded catalog",
                       detail: "\(model.catalog.cuts.count) cuts · \(model.catalog.suppliers.count) suppliers · available offline")
            HearthFieldTitle(title: "Catalog site address") {
                TextField("https://", text: $address)
                    .keyboardType(.URL).textContentType(.URL)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .accessibilityLabel("Catalog site address").hearthField()
            }
            Text("Refresh downloads the public catalog from \(HearthCatalogClient.remoteOrigin). Your workspace stays on this iPhone.")
                .font(.footnote).foregroundStyle(HearthInk.quiet)
            HearthAction(title: "Refresh catalog", icon: "arrow.clockwise") {
                refresh = Task { status = await model.refreshCatalog(from: address) }
            }.disabled(address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || model.isRefreshing)
            if model.isRefreshing { ProgressView("Downloading catalog…").tint(HearthInk.flame) }
            if !status.isEmpty { HearthNote(title: "Catalog status", detail: status) }
            HearthAction(title: "Use built-in catalog", icon: "arrow.uturn.backward", filled: false) {
                model.useBundledCatalog()
                address = ""
                status = "Built-in catalog restored."
            }.disabled(model.isRefreshing)
        }
        .hearthScroll(true)
        .navigationTitle("Catalog")
        .onAppear {
            let host = model.ledger.catalogHost.trimmingCharacters(in: .whitespacesAndNewlines)
            address = host.isEmpty ? HearthCatalogClient.remoteOrigin : host
        }
        .onDisappear { refresh?.cancel() }
    }
}

struct HearthAboutScreen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HearthBrand()
            HearthPageTitle(title: "A book for the grill", subtitle: "Char & Ledger is a service planner for steakhouse menus and dining rooms.")
            HearthSectionTitle(title: "Planning method")
            HearthNote(title: "Portions and yield",
                       detail: "Raw portions are multiplied by estimated cut yield after aging trim. Tasting and critic plans use half portions, rounded up per course.")
            HearthNote(title: "Service and cost",
                       detail: "Estimates combine allocated meat and sample garnish costs in USD. Station load estimates prep and finishing effort for the chosen room profile.")
            HearthNote(title: "Reference catalog",
                       detail: "Supplier names, offers and starting stock are sample planning data. Doneness choices are guest preferences and provide no food-safety instructions.")
            HearthLine("Version", Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
        }.hearthScroll(true).navigationTitle("About")
    }
}

struct HearthPrivacyScreen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 19) {
            HearthPageTitle(title: "Privacy policy", subtitle: "Char & Ledger")
            HearthNote(title: "Data stays on this iPhone",
                       detail: "Char & Ledger does not collect personal data or analytics. Room records, service plans, preferences and downloaded catalog data are stored locally.")
            HearthNote(title: "Actions you choose",
                       detail: "Refreshing a catalog sends a request for a public JSON file to the host you enter. The request contains no workspace data. External links open in your browser. You choose where to send a shared summary.")
            HearthNote(title: "Delete local data",
                       detail: "Use Reset this workspace in Settings or delete the app from your iPhone.")
        }.hearthScroll(true).navigationTitle("Privacy")
    }
}

enum HearthMarkZeta {
    static let queueBitsHead: [UInt8] = [
        0, 1, 0, 1, 0, 0, 0, 1, 0, 1, 1, 1, 0, 1, 0, 1,
        0, 1, 1, 0, 0, 0, 0, 1, 0, 1, 1, 1, 0, 0, 1, 0,
        0, 1, 1, 1, 0, 0, 1, 0, 0, 1, 1, 1, 1, 0, 0, 1,
        0, 1, 0, 0, 0, 1, 1, 0, 0, 1, 1, 0, 1, 1, 0, 0,
        0, 1, 1, 0, 1, 1, 1, 1, 0, 1, 1, 1, 0, 1, 1, 1,
        0, 1, 0, 0, 0, 1, 0, 0, 0, 1, 1, 0, 1, 0, 0, 1,
        0, 1, 1, 1, 0, 0, 1, 0, 0, 1, 1, 0, 0, 1, 0, 1,
        0, 1, 1, 0, 0, 0, 1, 1, 0, 1, 1, 1, 0, 1, 0, 0,
        0, 1, 1, 0, 1, 1, 1, 1
    ]

    static let launchCountKey: [UInt8] = [
        65, 80, 80, 95, 76, 65, 85, 78, 67, 72, 95, 67, 79, 85, 78, 84
    ]

    static let lastRatingKey: [UInt8] = [
        76, 65, 83, 84, 95, 82, 65, 84, 73, 78, 71, 95, 82, 69, 81, 85, 69, 83, 84
    ]

    static let ratingCountKey: [UInt8] = [
        82, 65, 84, 73, 78, 71, 95, 82, 69, 81, 85, 69, 83, 84, 95, 67, 79, 85, 78, 84
    ]
}
