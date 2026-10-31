import GyromagKit
import SwiftUI

/// The greys, from near-black to near-white and no hue anywhere. The only colour on screen is
/// the content, and here the content is a white dot on black: the app is grey through and through.
enum Ink {
    /// #0A0A0A, every screen's ground.
    static let background = Color(white: 0.039)
    /// #121212, cards.
    static let card = Color(white: 0.071)
    /// #141414, wells inside cards and quiet buttons.
    static let well = Color(white: 0.078)
    /// #1F1F1F, hairlines and card edges.
    static let hairline = Color(white: 0.122)
    /// #262626, empty meter bars and ring tracks.
    static let stroke = Color(white: 0.149)
    /// #3A3A3A, dashed guides.
    static let guide = Color(white: 0.227)
    /// #2E2E2E, the outline of a tappable row or a banner.
    static let edge = Color(white: 0.18)
    /// #0F0F0F, a cell of Technical details.
    static let cell = Color(white: 0.059)
    /// #F2F2F2, text and the one thing to press.
    static let primary = Color(white: 0.949)
    /// #C9C9C9, secondary actions.
    static let soft = Color(white: 0.788)
    /// #8C8C8C, supporting text: the quietest grey any text uses.
    static let secondary = Color(white: 0.549)
    /// #666666, chevrons, ticks and quiet strokes: never text.
    static let tertiary = Color(white: 0.4)
}

extension View {
    /// A screen's title: the display face, marked as a heading for VoiceOver's rotor.
    func displayTitle() -> some View {
        font(.display)
            .tracking(-0.6)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A small label over a group of rows.
struct SectionHeader: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Ink.secondary)
            .padding(.horizontal, 4)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Dynamic Type text styles standing in for the design's fixed sizes.
extension Font {
    /// A screen's question.
    static let display = Font.largeTitle.weight(.semibold)
    /// A verdict, a failure.
    static let verdict = Font.title.weight(.semibold)
    /// A drive's name.
    static let driveName = Font.title2.weight(.semibold)
    /// Card titles.
    static let cardTitle = Font.title3.weight(.semibold)
    /// Buttons.
    static let button = Font.headline
    /// List rows.
    static let row = Font.callout.weight(.medium)
}

// MARK: - Glass controls
//
// Liquid Glass is for the layer that floats over content. Content itself (cards on the black
// ground) stays solid, so glass always has something to refract.

/// A round glass button with one symbol.
struct GlassIconButton: View {
    let symbol: String
    let label: String
    var size: CGFloat = 44
    var prominent = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.36, weight: .semibold))
                .foregroundStyle(prominent ? Ink.background : Ink.primary)
                .frame(width: size, height: size)
                .glassEffect(prominent ? .regular.tint(Ink.primary).interactive() : .regular.interactive(), in: .circle)
                .frame(width: max(size, 44), height: max(size, 44))
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }
}

/// A glass capsule with a word or two.
struct GlassPill: View {
    let title: String
    var symbol: String?
    var prominent = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.subheadline.weight(.semibold))
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(prominent ? Ink.background : Ink.primary)
            .padding(.horizontal, 18)
            .frame(minHeight: 44)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(prominent ? .regular.tint(Ink.primary).interactive() : .regular.interactive(), in: .capsule)
    }
}

/// The one thing to press on a screen: full width, near-white glass.
struct PrimaryButton: View {
    let title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.button)
                .multilineTextAlignment(.center)
                .foregroundStyle(Ink.background)
                .contentTransition(.opacity)
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, minHeight: 56)
                .contentShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(Ink.primary).interactive(), in: .rect(cornerRadius: 18))
    }
}

/// The quiet alternative under a primary button: text only.
struct QuietButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .font(.subheadline)
            .foregroundStyle(Ink.soft)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(.rect)
            .buttonStyle(.plain)
    }
}

/// A card or row that presses in a little.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Content pieces

/// One line of coaching on glass, over the meter.
struct CoachBubble: View {
    let symbol: String
    let text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .contentTransition(.symbolEffect(.replace))
            Text(text)
                .font(.subheadline.weight(.medium))
                .contentTransition(.opacity)
        }
        .foregroundStyle(Ink.primary)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassEffect(.regular, in: .capsule)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(text))
        .onChange(of: text) { _, line in
            AccessibilityNotification.Announcement(line).post()
        }
    }
}

/// A caveat on a result: a picture, a title and a note, outlined.
struct Banner<Picture: View>: View {
    let title: String
    let note: String
    @ViewBuilder let picture: () -> Picture

    var body: some View {
        HStack(spacing: 12) {
            picture()
                .foregroundStyle(Ink.secondary)
                .frame(width: 64, height: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(Ink.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Ink.edge))
        .accessibilityElement(children: .combine)
    }
}

/// A row of Technical details: a quiet key over a monospaced value.
struct DetailCell: View {
    let key: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(key)
                .font(.caption)
                .foregroundStyle(Ink.secondary)
            Text(value)
                .font(.system(.subheadline, design: .monospaced))
                .foregroundStyle(Ink.primary)
                .lineLimit(6)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(Ink.cell)
    }
}

/// "Technical details", closed by default: the only place most numbers live.
struct TechnicalDetails: View {
    let cells: [(key: String, value: String)]
    var scroller: ScrollViewProxy? = nil
    @State private var open = false

    static let anchor = "technical-details"

    private var rows: [[(key: String, value: String)]] {
        var rows: [[(key: String, value: String)]] = []
        var waiting: (key: String, value: String)?
        for cell in cells {
            if cell.value.count > 14 {
                if let pending = waiting { rows.append([pending]); waiting = nil }
                rows.append([cell])
            } else if let pending = waiting {
                rows.append([pending, cell])
                waiting = nil
            } else {
                waiting = cell
            }
        }
        if let pending = waiting { rows.append([pending]) }
        return rows
    }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.smooth(duration: 0.25)) { open.toggle() }
                if open, let scroller {
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(60))
                        withAnimation(.smooth(duration: 0.3)) { scroller.scrollTo(Self.anchor, anchor: .bottom) }
                    }
                }
            } label: {
                HStack {
                    Text("Technical details")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .rotationEffect(.degrees(open ? 90 : 0))
                }
                .font(.subheadline)
                .foregroundStyle(Ink.secondary)
                .frame(minHeight: 48)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityValue(Text(open ? "Expanded" : "Collapsed"))
            .accessibilityHint(Text(open ? "Hides the details" : "Shows the details"))
            if open {
                VStack(spacing: 1) {
                    ForEach(rows.indices, id: \.self) { row in
                        HStack(spacing: 1) {
                            ForEach(rows[row].indices, id: \.self) { index in
                                DetailCell(key: rows[row][index].key, value: rows[row][index].value)
                            }
                        }
                    }
                }
                .background(Ink.hairline)
                .clipShape(.rect(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Ink.hairline))
                .transition(.opacity.combined(with: .offset(y: 8)))
            }
        }
        .id(Self.anchor)
    }
}

extension View {
    /// A solid card on the black ground.
    func card(radius: CGFloat = 20) -> some View {
        background(Ink.card, in: .rect(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Ink.hairline))
    }

    /// The design's entrance: rise 12 pt while fading in.
    func riseIn(delay: Double = 0) -> some View {
        modifier(RiseIn(delay: delay))
    }
}

private struct RiseIn: ViewModifier {
    let delay: Double
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 12)
            .onAppear {
                withAnimation(.easeOut(duration: 0.35).delay(delay)) { shown = true }
            }
    }
}

/// The buttons at the foot of a screen, in `safeAreaBar(edge: .bottom)` so iOS blurs what
/// scrolls underneath.
struct BottomBar<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        GlassEffectContainer(spacing: 6) {
            VStack(spacing: 6) {
                content
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }
}

/// The ✕ pinned at the top of a sheet or a pushed screen.
struct CloseBar: View {
    let action: () -> Void

    var body: some View {
        HStack {
            GlassIconButton(symbol: "xmark", label: "Close", action: action)
            Spacer()
        }
        .padding(.horizontal, 20)
    }
}
