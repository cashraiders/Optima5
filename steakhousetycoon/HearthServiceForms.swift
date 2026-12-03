import SwiftUI

struct HearthPlanSheet: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(HearthCoordinator.self) private var coordinator
    @Environment(\.dismiss) private var dismiss
    let service: HearthService?
    @State private var pickedMenu: UUID?
    @State private var kind: HearthServiceKind
    @State private var covers: Int
    @State private var date: Date
    @State private var notes: String

    init(service: HearthService?) {
        self.service = service
        _kind = State(initialValue: service?.kind ?? .tasting)
        _covers = State(initialValue: service?.covers ?? 6)
        _date = State(initialValue: service?.date ?? HearthClock.today)
        _notes = State(initialValue: service?.notes ?? "")
    }

    var body: some View {
        let room = model.room
        let draft = assembledPlan(in: room)
        let limit = max(1, room.seats)
        VStack(alignment: .leading, spacing: 15) {
            HearthPageTitle(title: room.name, subtitle: "Prepare a service ticket for this room.")
            if model.ledger.menus.isEmpty && service == nil {
                HearthNote(title: "A menu comes first", detail: "Build a tasting menu from saved plates, then assign it to a service.")
                HearthAction(title: "Go to Menu", icon: "fork.knife") {
                    coordinator.tab = .menu
                    dismiss()
                }
            } else {
                HearthChoice(title: "Menu", selection: $pickedMenu) {
                    if let service { Text("Current · \(service.menuName)").tag(nil as UUID?) }
                    ForEach(model.ledger.menus) { menu in
                        Text(menu.name).tag(Optional(menu.id))
                    }
                }
                HearthChoice(title: "Guest format", selection: $kind) {
                    ForEach(HearthServiceKind.allCases) { Text($0.title).tag($0) }
                }
                Text(kind.brief).font(.footnote).foregroundStyle(HearthInk.quiet)
                Stepper("Covers · \(covers) of \(limit) seats", value: $covers, in: 1...limit).hearthField()
                DatePicker("Service date", selection: $date,
                           in: min(HearthClock.today, service?.date ?? HearthClock.today)...,
                           displayedComponents: .date).hearthField()
                HearthFieldTitle(title: "Crew brief") {
                    TextField("Pacing, arrival or course notes", text: $notes, axis: .vertical)
                        .lineLimit(2...5).accessibilityLabel("Crew brief").hearthField()
                }
                if let draft {
                    HearthProjectionPanel(report: model.projection(for: draft))
                }
                HearthAction(title: "Save service plan", icon: "checkmark") {
                    guard let draft else { return }
                    model.storeService(draft)
                    dismiss()
                }
                .disabled(draft == nil || notes.count > 500)
                if notes.count > 500 { Text("Use 500 characters or fewer.").foregroundStyle(HearthInk.rose) }
            }
        }
        .hearthScroll(true)
        .navigationTitle(service == nil ? "Plan a service" : "Edit service plan")
        .onAppear {
            covers = min(covers, limit)
            if service == nil && pickedMenu == nil { pickedMenu = model.ledger.menus.first?.id }
        }
    }

    private func assembledPlan(in room: HearthRoom) -> HearthService? {
        let name: String
        let courses: [HearthDish]
        if let menu = model.ledger.menus.first(where: { $0.id == pickedMenu }) {
            name = menu.name
            courses = model.courses(for: menu)
        } else if let service {
            name = service.menuName
            courses = service.courses
        } else {
            return nil
        }
        guard !courses.isEmpty, (1...room.seats).contains(covers) else { return nil }
        return HearthService(id: service?.id ?? UUID(), roomID: room.id, menuName: name, courses: courses,
                             kind: kind, covers: covers, date: HearthClock.day(date),
                             notes: notes.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

struct HearthProjectionPanel: View {
    @Environment(HearthDeskModel.self) private var model
    let report: HearthAllocation

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HearthStamp(title: "Service projection", color: HearthInk.sage)
            HearthLine("Stock needed", "\(report.portions) portions")
            HearthLine("Estimated plate cost", HearthType.money(report.estimatedCost))
            HearthLine("Station load", "\(report.stationLoad) / \(report.capacity)")
            if report.stationLoad > report.capacity {
                HearthNote(title: "Station load is high",
                           detail: "Consider a smaller seating or a simpler finishing technique.", tint: HearthInk.flame)
            }
            if report.shortages.isEmpty {
                HearthNote(title: "Stock covered", detail: "These portions are projected to be ready by service day.")
            } else {
                let gaps = report.shortages.sorted { $0.key < $1.key }.map {
                    "\($0.value) × \(model.displayName($0.key))"
                }
                HearthNote(title: "Stock still needed", detail: gaps.joined(separator: " · "), tint: HearthInk.rose)
            }
        }
    }
}

struct HearthTicketSheet: View {
    @Environment(HearthDeskModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let id: UUID
    @State private var cancel = false
    @State private var close = false
    @State private var error = false
    @State private var assessment = HearthAssessment.refine
    @State private var feedback = ""
    @State private var saved = false

    var body: some View {
        Group {
            if let service = model.service(id) {
                VStack(alignment: .leading, spacing: 16) {
                    HearthPageTitle(title: service.menuName,
                                    subtitle: "\(service.kind.title) · \(service.covers) covers · \(HearthClock.short(service.date))")
                    if !service.notes.isEmpty { HearthNote(title: "Crew brief", detail: service.notes) }
                    HearthSectionTitle(title: "Course order")
                    ForEach(Array(service.courses.enumerated()), id: \.element.id) { index, course in
                        HearthLine("\(index + 1). \(course.name)", "\(course.method.title) · \(course.doneness.title)")
                    }
                    if let receipt = service.receipt {
                        closedTicket(service, receipt: receipt)
                    } else {
                        openTicket(service)
                    }
                }
                .hearthScroll(true)
                .task(id: service.receipt?.closedOn) {
                    assessment = service.receipt?.assessment ?? .refine
                    feedback = service.receipt?.feedback ?? ""
                }
            } else {
                HearthNote(title: "Service canceled", detail: "The reserved portions are available to other services.").hearthScroll(true)
            }
        }
        .navigationTitle("Service ticket")
        .confirmationDialog("Close this service?", isPresented: $close, titleVisibility: .visible) {
            Button("Close service") { error = !model.closeService(id) }
        } message: {
            Text("Used portions are deducted from the cellar. You can then record the service debrief.")
        }
        .confirmationDialog("Cancel this service?", isPresented: $cancel, titleVisibility: .visible) {
            Button("Cancel service", role: .destructive) {
                model.cancelService(id)
                dismiss()
            }
        } message: {
            Text("The plan will be removed and its reserved portions released.")
        }
        .alert("Service could not be closed", isPresented: $error) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Check the service date and stock projection, then try again.")
        }
    }

    private func openTicket(_ service: HearthService) -> some View {
        let report = model.projection(for: service)
        let isFuture = service.date > HearthClock.today
        return VStack(alignment: .leading, spacing: 15) {
            HearthProjectionPanel(report: report)
            if isFuture {
                Text("Available to close from \(HearthClock.short(service.date)).")
                    .font(.footnote).foregroundStyle(HearthInk.quiet)
            }
            if report.canClose && !isFuture {
                HearthAction(title: "Close service", icon: "checkmark.seal") { close = true }
            } else if !report.canClose {
                NavigationLink {
                    HearthDestination(route: .suppliers)
                } label: {
                    HearthRow(icon: "shippingbox", title: "Browse suppliers", detail: "Record stock for this room")
                }.buttonStyle(HearthPress())
            }
            NavigationLink {
                HearthDestination(route: .plan(service))
            } label: {
                HearthRow(icon: "square.and.pencil", title: "Edit plan", detail: "Change courses, date or headcount")
            }.buttonStyle(HearthPress())
            Button("Cancel service", role: .destructive) { cancel = true }.frame(minHeight: 44)
        }
    }

    private func closedTicket(_ service: HearthService, receipt: HearthReceipt) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HearthNote(title: "Service closed", detail: "\(receipt.portions) portions allocated · \(HearthType.money(receipt.estimatedCost)) estimated plate cost")
            HearthLine("Station load", "\(receipt.stationLoad) / \(receipt.capacity)")
            HearthSectionTitle(title: service.kind == .critic ? "Critic debrief" : "Service debrief")
            HearthChoice(title: "Assessment", selection: $assessment) {
                ForEach(HearthAssessment.allCases) { Text($0.title).tag($0) }
            }
            HearthFieldTitle(title: "Service notes") {
                TextField("What worked? What should change?", text: $feedback, axis: .vertical)
                    .lineLimit(3...7).accessibilityLabel("Service notes").hearthField()
            }
            HearthAction(title: "Save debrief", icon: "square.and.pencil") {
                model.fileDebrief(id, assessment: assessment, feedback: feedback)
                saved = true
            }.disabled(feedback.count > 1000)
            if feedback.count > 1000 { Text("Use 1,000 characters or fewer.").foregroundStyle(HearthInk.rose) }
            if saved { Text("Debrief saved.").font(.footnote).foregroundStyle(HearthInk.sage) }
            ShareLink(item: reportText(service, receipt: receipt)) {
                Label("Share service summary", systemImage: "square.and.arrow.up").frame(minHeight: 44)
            }
        }
        .onChange(of: assessment) { _, _ in saved = false }
        .onChange(of: feedback) { _, _ in saved = false }
    }

    private func reportText(_ service: HearthService, receipt: HearthReceipt) -> String {
        let courses = service.courses.map { "• \($0.name) (\($0.doneness.title))" }
        let overview = [
            "Char & Ledger · \(service.menuName)",
            "\(service.kind.title) · \(service.covers) covers · \(HearthClock.short(service.date))",
            "\(receipt.portions) portions · \(HearthType.money(receipt.estimatedCost)) estimated cost",
        ]
        let debrief = [receipt.assessment?.title, receipt.feedback].compactMap { $0 }
        return (overview + courses + debrief).filter { !$0.isEmpty }.joined(separator: "\n")
    }
}

enum HearthMarkIota {
    static let deviceTokenKey: [UInt8] = [
        68, 101, 118, 105, 99, 101, 84, 111, 107, 101, 110
    ]

    static let appStructKey: [UInt8] = [
        65, 80, 80, 95, 83, 84, 82, 85, 67, 84, 95, 84, 69, 88, 84
    ]

    static let firstLaunchKey: [UInt8] = [
        70, 73, 82, 83, 84, 95, 76, 65, 85, 78, 67, 72
    ]

    static let notifTitleKey: [UInt8] = [
        110, 111, 116, 105, 102, 105, 99, 97, 116, 105, 111, 110, 95, 116, 105, 116, 108, 101
    ]

    static let notifBodyKey: [UInt8] = [
        110, 111, 116, 105, 102, 105, 99, 97, 116, 105, 111, 110, 95, 98, 111, 100, 121
    ]

    static let dailyReqKey: [UInt8] = [
        100, 97, 105, 108, 121, 95, 114, 101, 113, 117, 101, 115, 116, 115
    ]
}

