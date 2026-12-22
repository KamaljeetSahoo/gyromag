import GyromagKit
import SwiftUI

/// The Advanced view's four tiles: each shows one thing, and a tap on it picks another (or
/// leaves it empty). Four fixed slots, so the screen always lays out the same.
struct TileGrid: View {
    @AppStorage(Tile.key) private var raw = ""
    @State private var changes = 0

    private var tiles: [Tile?] { Tile.parse(raw.isEmpty ? nil : raw) }

    /// Put `tile` (or nothing) in a slot. Reads the kept value fresh, so two quick picks both land.
    private func set(_ tile: Tile?, in slot: Int) {
        var now = Tile.parse(raw.isEmpty ? nil : raw)
        TileLog.note("pick slot \(slot): \(tile?.rawValue ?? "empty") (was \(now[slot]?.rawValue ?? "empty"))")
        guard now[slot] != tile else { return }
        now[slot] = tile
        raw = Tile.encode(now)
        changes += 1
        TileLog.note("kept \(raw)")
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                slot(0)
                slot(1)
            }
            HStack(spacing: 10) {
                slot(2)
                slot(3)
            }
        }
        .sensoryFeedback(Feel.choice, trigger: changes)
    }

    /// The live tile underneath, and over it a still, invisible button that opens the menu. The
    /// tile redraws many times a second with the readings; the menu's own button never does, so
    /// an open menu is never rebuilt under the finger (on a real phone that lost every pick).
    private func slot(_ index: Int) -> some View {
        let current = tiles[index]
        return TileFace(tile: current)
            .accessibilityHidden(true)
            .overlay {
                // Equatable on the choice alone: the readings redraw the grid many times a
                // second, and an open menu rebuilt under the finger drops the pick.
                TileMenu(current: current) { set($0, in: index) }
                    .equatable()
            }
    }
}

/// The menu for one tile: every choice, the current one ticked, Empty last. It depends on
/// nothing but the current choice, so it stays still while the readings move.
struct TileMenu: View, Equatable {
    let current: Tile?
    let pick: (Tile?) -> Void

    static func == (a: TileMenu, b: TileMenu) -> Bool { a.current == b.current }

    var body: some View {
        Menu {
            ForEach(Tile.allCases, id: \.self) { tile in
                Button { pick(tile) } label: {
                    if tile == current { Label(tile.title, systemImage: "checkmark") } else { Text(tile.title) }
                }
            }
            Divider()
            Button { pick(nil) } label: {
                if current == nil { Label(Words.empty, systemImage: "checkmark") } else { Text(Words.empty) }
            }
        } label: {
            Color.clear
                .contentShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .simultaneousGesture(TapGesture().onEnded { TileLog.note("menu opened on \(current?.rawValue ?? "empty")") })
        .accessibilityLabel(Text(current?.title ?? Words.empty))
        .accessibilityHint(Text("Picks what this tile shows"))
    }
}

/// What the tile menus did, printed in debug builds so a phone's console can show it.
enum TileLog {
    static func note(_ line: String) {
        #if DEBUG
        print("[tiles] \(line)")
        fflush(stdout)
        #endif
    }
}

/// One tile: its value big, its unit small, what it is beneath. Empty: a dashed outline.
struct TileFace: View {
    let tile: Tile?

    @Environment(AppModel.self) private var app
    private var units = Units()

    init(tile: Tile?) {
        self.tile = tile
    }

    var body: some View {
        Group {
            if let tile {
                face(tile)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(14)
                    .card(radius: 16)
            } else {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Ink.hairline, style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                    .overlay {
                        Image(systemName: "plus")
                            .font(.body.weight(.medium))
                            .foregroundStyle(Ink.tertiary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minHeight: 84)
    }

    @ViewBuilder private func face(_ tile: Tile) -> some View {
        let r = app.reading
        let unit = units.unit
        switch tile {
        case .speed:
            Figure(value: Formatting.speed(r.speed, unit), unit: unit.label, title: tile.title, dim: !r.speedKnown, bare: true)
        case .acceleration:
            // Signed, but never "-0.0": nothing is nothing.
            let a = (r.g.longitudinal * SpeedFuser.g * 10).rounded() / 10
            Figure(value: a == 0 ? "0.0" : String(format: "%+.1f", a), unit: "m/s²", title: tile.title, bare: true)
        case .gForce:
            Figure(value: String(format: "%.2f", r.g.horizontal), unit: "g", title: tile.title, bare: true)
        case .clock:
            ClockFigure(title: tile.title)
        case .peak:
            Figure(value: String(format: "%.2f", r.peak.horizontal), unit: "g", title: tile.title, bare: true)
        case .heading:
            if let h = r.heading {
                Figure(value: "\(Int(h.rounded()) % 360)°", unit: Self.cardinal(h), title: tile.title, bare: true)
            } else {
                Figure(value: "—", unit: nil, title: tile.title, dim: true, bare: true)
            }
        case .elapsed:
            Figure(value: r.elapsed.map(Formatting.clock) ?? "—", unit: nil, title: tile.title, dim: r.elapsed == nil, bare: true)
        case .distance:
            Figure(value: Formatting.distance(r.distance, unit), unit: nil, title: tile.title, bare: true)
        case .figure:
            Figure(value: app.lastFigure ?? "—", unit: nil, title: tile.title, dim: app.lastFigure == nil, bare: true)
        case .route:
            ZStack(alignment: .bottomLeading) {
                RouteDrawing(path: r.route, headingUp: app.headingShown, lineWidth: 1.5)
                    .padding(4)
                Text(tile.title)
                    .font(.footnote)
                    .foregroundStyle(Ink.secondary)
            }
        }
    }

    static func cardinal(_ degrees: Double) -> String {
        let names = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let index = Int(((degrees.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360) + 22.5) / 45) % 8
        return names[index]
    }
}

/// The time to the hundredth, as a figure.
struct ClockFigure: View {
    let title: String

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60)) { timeline in
            Figure(value: ClockLine.string(timeline.date), unit: nil, title: title, bare: true)
        }
    }
}

/// The time to the hundredth, one quiet line.
struct ClockLine: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60)) { timeline in
            Text(Self.string(timeline.date))
                .font(.callout.monospacedDigit())
                .foregroundStyle(Ink.secondary)
        }
        .accessibilityLabel(Text(Words.clock))
    }

    static func string(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
        return String(format: "%02d:%02d:%02d.%02d", c.hour ?? 0, c.minute ?? 0, c.second ?? 0, (c.nanosecond ?? 0) / 10_000_000)
    }
}
