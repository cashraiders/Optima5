import SwiftUI

struct HearthIgnition: View {
    private static let burnSeconds = 1.16
    static let duration = Duration.seconds(burnSeconds)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var started = Date()

    var body: some View {
        ZStack {
            HearthBackdrop()
            VStack(spacing: 21) {
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { frame in
                    let elapsed = frame.date.timeIntervalSince(started)
                    let progress = reduceMotion ? 1 : min(1, max(0, elapsed / Self.burnSeconds))
                    burner(progress: progress)
                }
                .accessibilityHidden(true)

                Text("Char & Ledger")
                    .font(HearthType.display(.largeTitle))
                    .tracking(-0.7)
                    .foregroundStyle(HearthInk.paper)
                HearthStamp(title: "Opening the service book", color: HearthInk.quiet)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func burner(progress: Double) -> some View {
        let intensity = 1 - pow(1 - progress, 3)
        return ZStack {
            RadialGradient(colors: [HearthInk.copper.opacity(0.39 * intensity), HearthInk.deep.opacity(0)],
                           center: .center, startRadius: 4, endRadius: 119)
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                for index in 0..<48 {
                    let angle = Double(index) * .pi / 24 - .pi / 2
                    let major = index.isMultiple(of: 4)
                    let inner = major ? 88.0 : 91.0
                    var tick = Path()
                    tick.move(to: CGPoint(x: center.x + cos(angle) * inner,
                                          y: center.y + sin(angle) * inner))
                    tick.addLine(to: CGPoint(x: center.x + cos(angle) * 96,
                                             y: center.y + sin(angle) * 96))
                    let lit = Double(index) / 48 <= progress
                    context.stroke(tick, with: .color((lit ? HearthInk.flame : HearthInk.edge).opacity(major ? 0.85 : 0.5)),
                                   lineWidth: major ? 1.2 : 0.8)
                }
                for index in 0..<9 {
                    let flight = max(0, progress - Double(index % 4) * 0.09)
                    let angle = Double(index) * 2.4 + flight * 0.8
                    let radius = 23 + flight * (57 + Double(index % 3) * 17)
                    let dot = CGRect(x: center.x + cos(angle) * radius,
                                     y: center.y + sin(angle) * radius,
                                     width: index.isMultiple(of: 3) ? 3 : 2, height: 2)
                    context.fill(Path(ellipseIn: dot),
                                 with: .color(HearthInk.flame.opacity(reduceMotion ? 0 : sin(flight * .pi) * 0.65)))
                }
            }
            Circle().strokeBorder(HearthInk.edge.opacity(0.65)).frame(width: 158, height: 158)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(HearthInk.actionWash, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .frame(width: 158, height: 158)
                .rotationEffect(.degrees(-90))
            Circle().strokeBorder(HearthInk.copper.opacity(0.26)).frame(width: 126, height: 126)
            HearthSpark()
                .fill(LinearGradient(colors: [HearthInk.paper, HearthInk.flame, HearthInk.copper],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 54, height: 78)
                .scaleEffect(0.72 + intensity * 0.28)
                .opacity(0.35 + intensity * 0.65)
                .shadow(color: HearthInk.copper.opacity(0.60 * intensity), radius: 15)
        }
        .frame(width: 240, height: 240)
    }
}

private struct HearthWalkChapter: Identifiable {
    let section: String
    let title: String
    let detail: String
    let image: ImageResource
    let symbol: String
    let caption: String
    let sample: String
    let tint: Color
    var id: String { section }

    static let guide: [Self] = [
        .init(section: "Cellar", title: "Know what’s ready.",
              detail: "Record deliveries and choose an aging profile. The Cellar shows which cuts will be ready on service day.",
              image: .cellarEditorial, symbol: "shippingbox", caption: "Dry-aged ribeye",
              sample: "Check yield and ready dates", tint: HearthInk.sage),
        .init(section: "Menu", title: "Build the tasting.",
              detail: "Choose a cut, technique, doneness, side and sauce. Save your plates and arrange them into a tasting menu.",
              image: .hearthPhoto, symbol: "fork.knife", caption: "Coal House Ribeye",
              sample: "Choose a side and sauce", tint: HearthInk.flame),
        .init(section: "Service", title: "Run the room.",
              detail: "Check portions, cost and station load before opening the doors. Close the ticket to allocate stock and save the debrief.",
              image: .roomEditorial, symbol: "list.bullet.clipboard", caption: "House Tasting",
              sample: "Plan the seating and service", tint: HearthInk.rose)
    ]
}

struct HearthWalkthrough: View {
    let finish: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0

    var body: some View {
        let chapters = HearthWalkChapter.guide
        VStack(spacing: 10) {
            HStack {
                HearthBrand()
                Spacer(minLength: 10)
                Button("Skip guide", action: finish)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(HearthInk.panel, in: Capsule())
                    .overlay { Capsule().strokeBorder(HearthInk.edge).allowsHitTesting(false) }
                    .buttonStyle(HearthPress())
            }
            .padding(.horizontal, HearthType.inset)

            HStack(spacing: 6) {
                ForEach(chapters.indices, id: \.self) { position in
                    Capsule()
                        .fill(position <= index ? chapters[index].tint : HearthInk.edge)
                        .frame(height: 3)
                }
            }
            .padding(.horizontal, HearthType.inset)
            .accessibilityLabel("Step \(index + 1) of \(chapters.count)")

            GeometryReader { available in
                TabView(selection: $index) {
                    ForEach(chapters.indices, id: \.self) { position in
                        chapterPage(chapters[position], height: available.size.height)
                            .tag(position)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .transaction { transaction in
                    if reduceMotion { transaction.animation = nil }
                }
            }

            HStack(spacing: 9) {
                if index > 0 {
                    Button { turnPage(to: index - 1) } label: {
                        Image(systemName: "arrow.left")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(HearthInk.paper)
                            .frame(width: 52, height: 52)
                            .hearthPanel(corner: HearthType.smallCorner)
                    }
                    .buttonStyle(HearthPress())
                    .accessibilityLabel("Previous")
                }
                HearthAction(title: index == chapters.count - 1 ? "Open the desk" : "Continue",
                             icon: index == chapters.count - 1 ? "list.bullet.clipboard" : "book") {
                    if index == chapters.count - 1 { finish() }
                    else { turnPage(to: index + 1) }
                }
            }
            .padding(.horizontal, HearthType.inset)
            .padding(.bottom, 8)
        }
        .frame(maxWidth: 580)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { HearthBackdrop() }
    }

    private func chapterPage(_ chapter: HearthWalkChapter, height: CGFloat) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                HearthEditorialPhoto(image: chapter.image, label: chapter.section, symbol: chapter.symbol,
                                     tint: chapter.tint, height: min(390, max(190, height - 250))) {
                    HearthHeroCaption(title: chapter.caption, detail: chapter.sample)
                }
                HearthEditorialTitle(title: chapter.title)
                Text(chapter.detail)
                    .font(.body)
                    .foregroundStyle(HearthInk.quiet)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, HearthType.inset)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private func turnPage(to position: Int) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.26)) {
            index = position
        }
    }
}

enum HearthMarkTheta {
    static let agreeLabel: [UInt8] = [65, 103, 114, 101, 101]
    static let urlField: [UInt8] = [117, 114, 108]
    static let titleField: [UInt8] = [116, 105, 116, 108, 101]
    static let bodyField: [UInt8] = [98, 111, 100, 121]
}
