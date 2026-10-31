import GyromagKit
import SwiftUI

/// The picture: a ring for 1 g, a dashed one for half, and the dot leaning the way the car
/// pulls. Up is accelerating, down is braking, right is a right-hand bend. The dot is hollow
/// while forward is still the mount's guess. A faint line through the middle stays level with
/// the world, so the phone can be set square on its mount; it brightens when it is. Advanced
/// adds the compass rose turning with the car and the drive's trace gathering under the dot.
struct GBall: View {
    let g: CarG
    let peak: CarG
    let trail: [CGPoint]
    let found: Bool
    var advanced = false
    /// Every reading so far, for the trace.
    var trace: [CGPoint] = []
    /// Unwrapped degrees, for the rose; nil before the compass has spoken.
    var heading: Double?
    /// The phone's lean, degrees; nil when flat. Drawn only with `level`.
    var roll: Double?
    var level = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The edge of the ring is this many g.
    static let edge = 1.28

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let r = size / 2
            let scale = r / Self.edge
            let dot = Self.clamped(lateral: g.lateral, longitudinal: g.longitudinal)
            ZStack {
                if level, let roll {
                    let square = DriveEngine.offSquare(roll) < 0.7
                    Path { path in
                        path.move(to: CGPoint(x: r - scale * 1.24, y: r))
                        path.addLine(to: CGPoint(x: r + scale * 1.24, y: r))
                    }
                    .stroke(square ? Ink.guide : Ink.hairline, lineWidth: square ? 1.5 : 1)
                    .rotationEffect(.degrees(-roll))
                    .animation(reduceMotion ? nil : .smooth(duration: 0.2), value: roll)
                    .animation(.smooth(duration: 0.3), value: square)
                }
                if advanced {
                    Canvas { context, _ in
                        let step = max(1, trace.count / 2500)
                        var index = 0
                        while index < trace.count {
                            let p = Self.clamped(lateral: trace[index].x, longitudinal: trace[index].y)
                            let rect = CGRect(x: r + p.x * scale - 1.5, y: r - p.y * scale - 1.5, width: 3, height: 3)
                            context.fill(Path(ellipseIn: rect), with: .color(Ink.primary.opacity(0.22)))
                            index += step
                        }
                    }
                    .allowsHitTesting(false)
                    CompassRose()
                        .rotationEffect(.degrees(-(heading ?? 0)))
                        .animation(reduceMotion ? nil : .smooth(duration: 0.6), value: heading)
                        .opacity(heading == nil ? 0.35 : 1)
                        .animation(.smooth(duration: 0.4), value: heading == nil)
                }
                Circle()
                    .stroke(Ink.stroke, lineWidth: 1.5)
                Circle()
                    .stroke(Ink.guide, style: StrokeStyle(lineWidth: 1.2, dash: [4, 5]))
                    .frame(width: scale * 2, height: scale * 2)
                Circle()
                    .stroke(Ink.hairline, lineWidth: 1)
                    .frame(width: scale, height: scale)
                Path { path in
                    path.move(to: CGPoint(x: r, y: r - scale * 1.18))
                    path.addLine(to: CGPoint(x: r, y: r + scale * 1.18))
                    path.move(to: CGPoint(x: r - scale * 1.18, y: r))
                    path.addLine(to: CGPoint(x: r + scale * 1.18, y: r))
                }
                .stroke(Ink.hairline, style: StrokeStyle(lineWidth: 1, dash: [2, 6]))
                if !advanced {
                    Text("1 g")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Ink.tertiary)
                        .padding(.horizontal, 4)
                        .background(Ink.background)
                        .offset(y: -scale)
                }
                Canvas { context, _ in
                    let count = trail.count
                    for (index, point) in trail.enumerated() {
                        let p = Self.clamped(lateral: point.x, longitudinal: point.y)
                        let age = Double(index + 1) / Double(max(count, 1))
                        let rect = CGRect(x: r + p.x * scale - 2, y: r - p.y * scale - 2, width: 4, height: 4)
                        context.fill(Path(ellipseIn: rect), with: .color(Ink.primary.opacity(0.08 + 0.3 * age)))
                    }
                }
                .allowsHitTesting(false)
                if peak.horizontal > 0.15 {
                    let p = Self.clamped(lateral: peak.lateral, longitudinal: peak.longitudinal)
                    Circle()
                        .strokeBorder(Ink.soft, lineWidth: 1.5)
                        .frame(width: 18, height: 18)
                        .offset(x: p.x * scale, y: -p.y * scale)
                        .transition(.opacity)
                }
                ZStack {
                    Circle()
                        .fill(found ? Ink.primary : Ink.background)
                    Circle()
                        .strokeBorder(Ink.primary, lineWidth: 2.5)
                }
                .frame(width: 24, height: 24)
                .offset(x: dot.x * scale, y: -dot.y * scale)
                .animation(reduceMotion ? nil : .linear(duration: 1 / 30), value: g)
                .animation(.smooth(duration: 0.3), value: found)
            }
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("G meter"))
        .accessibilityValue(Text(Self.spoken(g)))
        .accessibilityAddTraits(.updatesFrequently)
    }

    /// Kept inside the ring.
    static func clamped(lateral: Double, longitudinal: Double) -> CGPoint {
        let size = (lateral * lateral + longitudinal * longitudinal).squareRoot()
        guard size > edge * 0.96 else { return CGPoint(x: lateral, y: longitudinal) }
        let k = edge * 0.96 / size
        return CGPoint(x: lateral * k, y: longitudinal * k)
    }

    static func spoken(_ g: CarG) -> String {
        let lon = g.longitudinal >= 0 ? "accelerating" : "braking"
        let lat = g.lateral >= 0 ? "right" : "left"
        return "\(Formatting.g(abs(g.longitudinal))) \(lon), \(Formatting.g(abs(g.lateral))) \(lat)"
    }
}

/// A drive's whole trace: every sample as a faint dot inside the ring, the hardest pull ringed.
struct GTrace: View {
    let samples: [DriveSample]
    let peak: CarG
    var showsRings = true

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let r = size / 2
            let scale = r / GBall.edge
            ZStack {
                if showsRings {
                    Circle()
                        .stroke(Ink.stroke, lineWidth: 1.2)
                    Circle()
                        .stroke(Ink.guide, style: StrokeStyle(lineWidth: 1, dash: [4, 5]))
                        .frame(width: scale * 2, height: scale * 2)
                    Circle()
                        .stroke(Ink.hairline, lineWidth: 1)
                        .frame(width: scale, height: scale)
                }
                Canvas { context, _ in
                    let step = max(1, samples.count / 2500)
                    let small = size < 100
                    let dot = small ? 2.2 : max(1.2, size / 110)
                    let ink = Ink.primary.opacity(small ? 0.7 : 0.28)
                    var index = 0
                    while index < samples.count {
                        let s = samples[index]
                        let p = GBall.clamped(lateral: s.lateral, longitudinal: s.longitudinal)
                        let rect = CGRect(x: r + p.x * scale - dot / 2, y: r - p.y * scale - dot / 2, width: dot, height: dot)
                        context.fill(Path(ellipseIn: rect), with: .color(ink))
                        index += step
                    }
                }
                if peak.horizontal > 0.15, showsRings {
                    let p = GBall.clamped(lateral: peak.lateral, longitudinal: peak.longitudinal)
                    Circle()
                        .strokeBorder(Ink.primary, lineWidth: 1.5)
                        .frame(width: max(10, size / 16), height: max(10, size / 16))
                        .offset(x: p.x * scale, y: -p.y * scale)
                }
            }
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
