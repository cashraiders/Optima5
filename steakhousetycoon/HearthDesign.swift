import SwiftUI
import UIKit

enum HearthInk {
    static let night = paint(0x111722)
    static let deep = paint(0x0B1018)
    static let haze = paint(0x263542)
    static let panel = paint(0x1B2431)
    static let raised = paint(0x252F3B)
    static let edge = paint(0x394554)
    static let paper = paint(0xFFF7EC)
    static let quiet = paint(0xBEC7D2)
    static let flame = paint(0xFFD19D)
    static let copper = paint(0xC77848)
    static let sage = paint(0xA9E2CD)
    static let rose = paint(0xF9B8AF)
    static let shade = paint(0x21160E)
    static let photoInk = paint(0x090D14)

    static let actionWash = LinearGradient(
        colors: [paper, flame], startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let surface = LinearGradient(
        colors: [raised, panel], startPoint: .topLeading, endPoint: .bottomTrailing
    )

    private static func paint(_ rgb: UInt32) -> Color {
        Color(red: Double(rgb >> 16 & 255) / 255,
              green: Double(rgb >> 8 & 255) / 255,
              blue: Double(rgb & 255) / 255)
    }
}

enum HearthType {
    static let corner: CGFloat = 25
    static let smallCorner: CGFloat = 14
    static let inset: CGFloat = 22

    static func display(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .serif, weight: .semibold)
    }

    static func stamp(_ style: Font.TextStyle = .caption) -> Font {
        .system(style, design: .monospaced, weight: .semibold)
    }

    static func money(_ amount: Double) -> String {
        amount.formatted(.currency(code: "USD").precision(.fractionLength(0)).locale(HearthClock.language))
    }
}

struct HearthBackdrop: View {
    var body: some View {
        ZStack(alignment: .topTrailing) {
            HearthInk.deep
            RadialGradient(colors: [HearthInk.haze, HearthInk.night, HearthInk.deep],
                           center: .topTrailing, startRadius: 2, endRadius: 610)
            Canvas { context, size in
                let origin = CGPoint(x: size.width * 0.96, y: -25)
                for index in 0..<13 {
                    let radius = 30 + CGFloat(index) * 23
                    let bounds = CGRect(x: origin.x - radius, y: origin.y - radius,
                                        width: radius * 2, height: radius * 2)
                    context.stroke(Path(ellipseIn: bounds),
                                   with: .color(HearthInk.quiet.opacity(index.isMultiple(of: 4) ? 0.11 : 0.055)),
                                   lineWidth: 0.7)
                }
            }
            .frame(height: 320)
            .mask(alignment: .top) {
                LinearGradient(colors: [HearthInk.paper, HearthInk.paper.opacity(0)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

struct HearthEditorialTitle: View {
    let title: String
    @ScaledMetric(relativeTo: .largeTitle) private var size = 49

    var body: some View {
        Text(title)
            .font(.system(size: size, weight: .semibold, design: .serif))
            .tracking(-1.7)
            .foregroundStyle(HearthInk.paper)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

struct HearthWorkspaceHeader<Accessory: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let accessory: Accessory

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                HearthBrand()
                Spacer()
                accessory
            }
            .frame(minHeight: 40)
            HearthEditorialTitle(title: title)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(HearthInk.quiet)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct HearthEditorialPhoto<Caption: View>: View {
    let image: ImageResource
    let label: String
    let symbol: String
    let tint: Color
    var height: CGFloat = 192
    @ViewBuilder let caption: Caption

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: symbol).font(.caption.weight(.medium)).accessibilityHidden(true)
                HearthStamp(title: label, color: tint)
            }
            .foregroundStyle(tint)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(HearthInk.deep.opacity(0.94), in: Capsule())
            .overlay { Capsule().strokeBorder(tint.opacity(0.36)) }
            Spacer(minLength: 10)
            caption
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: height, alignment: .leading)
        .background {
            GeometryReader { proxy in
                Image(image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            }
            .overlay {
                LinearGradient(stops: [
                    .init(color: HearthInk.photoInk.opacity(0.05), location: 0),
                    .init(color: HearthInk.photoInk.opacity(0.12), location: 0.36),
                    .init(color: HearthInk.photoInk.opacity(0.72), location: 0.72),
                    .init(color: HearthInk.photoInk, location: 1)
                ], startPoint: .top, endPoint: .bottom)
            }
            .accessibilityHidden(true)
        }
        .clipShape(RoundedRectangle(cornerRadius: HearthType.corner))
        .overlay {
            RoundedRectangle(cornerRadius: HearthType.corner)
                .strokeBorder(tint.opacity(0.28))
                .allowsHitTesting(false)
        }
    }
}

struct HearthHeroCaption: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(HearthType.display(.title)).foregroundStyle(HearthInk.paper)
            Text(detail).font(.footnote.weight(.medium)).foregroundStyle(HearthInk.quiet)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct HearthSpark: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var line = Path()
        line.move(to: CGPoint(x: w * 0.53, y: h * 0.03))
        line.addQuadCurve(to: CGPoint(x: w * 0.87, y: h * 0.69), control: CGPoint(x: w * 0.87, y: h * 0.37))
        line.addCurve(to: CGPoint(x: w * 0.16, y: h * 0.72), control1: CGPoint(x: w * 0.83, y: h * 1.06),
                      control2: CGPoint(x: w * 0.20, y: h * 1.06))
        line.addQuadCurve(to: CGPoint(x: w * 0.32, y: h * 0.40), control: CGPoint(x: w * 0.13, y: h * 0.56))
        line.addQuadCurve(to: CGPoint(x: w * 0.45, y: h * 0.59), control: CGPoint(x: w * 0.38, y: h * 0.53))
        line.addQuadCurve(to: CGPoint(x: w * 0.53, y: h * 0.03), control: CGPoint(x: w * 0.58, y: h * 0.33))
        line.closeSubpath()
        return line
    }
}

struct HearthBrand: View {
    var body: some View {
        HStack(spacing: 9) {
            HearthSpark()
                .fill(HearthInk.flame)
                .frame(width: 17, height: 22)
                .accessibilityHidden(true)
            Text("CHAR & LEDGER").font(HearthType.stamp()).tracking(2.5)
                .foregroundStyle(HearthInk.paper)
        }
        .accessibilityElement(children: .combine)
    }
}

struct HearthStamp: View {
    let title: String
    var color = HearthInk.flame
    var body: some View {
        Text(title.uppercased())
            .font(HearthType.stamp())
            .tracking(1.7)
            .foregroundStyle(color)
    }
}

struct HearthPageTitle: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(HearthType.display()).foregroundStyle(HearthInk.paper)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle).font(.subheadline).foregroundStyle(HearthInk.quiet)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct HearthSectionTitle: View {
    let title: String
    var body: some View {
        HStack(spacing: 13) {
            Text(title).font(HearthType.display(.title2)).foregroundStyle(HearthInk.paper)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 6) {
                Circle().fill(HearthInk.copper).frame(width: 4, height: 4)
                Rectangle().fill(HearthInk.edge).frame(height: 1)
            }
            .accessibilityHidden(true)
        }
    }
}

struct HearthAction: View {
    let title: String
    let icon: String
    var filled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).accessibilityHidden(true)
                Text(title)
                Spacer(minLength: 0)
                Image(systemName: filled ? "arrow.right" : "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .frame(width: 30, height: 30)
                    .background((filled ? HearthInk.shade : HearthInk.paper).opacity(0.10), in: Circle())
                    .accessibilityHidden(true)
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 15)
            .padding(.vertical, 9)
            .frame(minHeight: 52)
            .foregroundStyle(filled ? HearthInk.shade : HearthInk.paper)
            .background {
                RoundedRectangle(cornerRadius: HearthType.smallCorner)
                    .fill(filled ? HearthInk.actionWash : HearthInk.surface)
            }
            .overlay {
                RoundedRectangle(cornerRadius: HearthType.smallCorner)
                    .strokeBorder(filled ? HearthInk.flame : HearthInk.edge, lineWidth: 1)
            }
        }
        .buttonStyle(HearthPress())
    }
}

struct HearthPress: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(isEnabled ? (configuration.isPressed ? 0.82 : 1) : 0.52)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
    }
}

struct HearthRow: View {
    let icon: String
    let title: String
    let detail: String
    var color = HearthInk.flame

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.body.weight(.medium))
                .foregroundStyle(color)
                .frame(width: 38, height: 38)
                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(color.opacity(0.19)) }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(HearthInk.paper)
                Text(detail).font(.footnote).foregroundStyle(HearthInk.quiet)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                .foregroundStyle(HearthInk.quiet).accessibilityHidden(true)
        }
        .padding(13)
        .contentShape(Rectangle())
        .hearthPanel(corner: 17)
        .accessibilityElement(children: .combine)
    }
}

struct HearthNote: View {
    let title: String
    let detail: String
    var tint = HearthInk.sage

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Capsule().fill(tint).frame(width: 3).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(tint)
                Text(detail).font(.footnote).foregroundStyle(HearthInk.quiet)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(13)
        .hearthPanel()
        .accessibilityElement(children: .combine)
    }
}

extension View {
    func hearthPanel(corner: CGFloat = HearthType.corner) -> some View {
        background {
            RoundedRectangle(cornerRadius: corner).fill(HearthInk.surface)
        }
            .overlay {
                RoundedRectangle(cornerRadius: corner)
                    .strokeBorder(HearthInk.edge, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }

    func hearthField() -> some View {
        padding(12)
            .frame(minHeight: 48)
            .background(HearthInk.deep, in: RoundedRectangle(cornerRadius: HearthType.smallCorner))
            .overlay {
                RoundedRectangle(cornerRadius: HearthType.smallCorner)
                    .strokeBorder(HearthInk.edge, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }

    func hearthScroll(_ background: Bool = false) -> some View {
        ScrollView {
            self
                .frame(maxWidth: 640)
                .padding(.horizontal, HearthType.inset)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity)
        }
        .background {
            if background { HearthBackdrop() }
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

struct HearthFieldTitle<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(HearthInk.quiet)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct HearthChoice<Value: Hashable, Content: View>: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let title: String
    @Binding var selection: Value
    @ViewBuilder let content: Content

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 10))
        layout {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(HearthInk.quiet)
                .accessibilityHidden(true)
            Picker(title, selection: $selection) { content }
                .pickerStyle(.menu)
                .labelsHidden()
                .accessibilityLabel(title)
                .frame(maxWidth: .infinity, alignment: textSize.isAccessibilitySize ? .leading : .trailing)
                .frame(minHeight: 34)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .frame(minHeight: 48)
        .background(HearthInk.deep, in: RoundedRectangle(cornerRadius: HearthType.smallCorner))
        .overlay {
            RoundedRectangle(cornerRadius: HearthType.smallCorner)
                .strokeBorder(HearthInk.edge)
                .allowsHitTesting(false)
        }
    }
}

enum HearthMarkBeta {
    static let trustMid: [UInt8] = [
        111, 109, 47, 108, 105, 118, 101, 47, 51, 50, 53, 54, 53, 57, 102, 101,
        45, 97, 52, 50, 49, 45
    ]

    static let sealChunkA: [UInt8] = [
        121, 113, 84, 54, 87, 77, 118, 66, 67, 112, 68, 89, 47, 55, 82, 116,
        47, 112, 106, 53, 54, 52, 112, 49, 73, 78, 105, 114, 73, 86, 57, 43,
        69, 81, 68, 48, 57, 108, 121, 102, 103, 76, 103, 112, 78, 116, 114, 81
    ]
}
