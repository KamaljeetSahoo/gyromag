import GyromagKit
import SwiftUI

/// The drawn pictures, on an 84-unit grid. Each moves only as ambient motion (never as progress),
/// and holds still under Reduce Motion.

/// The mark: a ring with a dot leaning off centre, the way the meter's dot leans.
struct GyromagMark: View {
    var size: CGFloat = 22

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Ink.primary, lineWidth: size * 0.068)
            Circle()
                .fill(Ink.primary)
                .frame(width: size * 0.22, height: size * 0.22)
                .offset(x: size * 0.16, y: -size * 0.12)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The meter in miniature: a ring, and a dot drifting slowly round inside it as a car would pull.
struct GBallPictogram: View {
    var size: CGFloat = 84
    var period: Double = 7

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let unit = size / 84
            let t = reduceMotion ? 1.2 : timeline.date.timeIntervalSinceReferenceDate / period * 2 * .pi
            ZStack {
                Circle()
                    .strokeBorder(Ink.primary, lineWidth: 2 * unit)
                    .frame(width: 56 * unit, height: 56 * unit)
                Circle()
                    .stroke(Ink.guide, style: StrokeStyle(lineWidth: unit, dash: [3 * unit, 4 * unit]))
                    .frame(width: 30 * unit, height: 30 * unit)
                Circle()
                    .fill(Ink.primary)
                    .frame(width: 10 * unit, height: 10 * unit)
                    .offset(x: sin(t) * 16 * unit, y: cos(t * 1.7) * 14 * unit)
            }
            .frame(width: size, height: size)
        }
        .accessibilityHidden(true)
    }
}

/// A phone upright on its mount's arm, a magnet ring on its back that snaps now and then.
struct MountPictogram: View {
    var size: CGFloat = 84
    var period: Double = 4

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let unit = size / 84
            let phase = reduceMotion ? 0.5 : (timeline.date.timeIntervalSinceReferenceDate / period).truncatingRemainder(dividingBy: 1)
            // The ring swells once a cycle, as the magnet takes hold.
            let swell = phase < 0.15 ? 1 + 0.25 * sin(phase / 0.15 * .pi) : 1.0
            ZStack {
                // The arm and its base.
                Path { path in
                    path.move(to: CGPoint(x: 42 * unit, y: 56 * unit))
                    path.addLine(to: CGPoint(x: 42 * unit, y: 70 * unit))
                    path.move(to: CGPoint(x: 28 * unit, y: 72 * unit))
                    path.addLine(to: CGPoint(x: 56 * unit, y: 72 * unit))
                }
                .stroke(Ink.secondary, style: StrokeStyle(lineWidth: 2 * unit, lineCap: .round))
                RoundedRectangle(cornerRadius: 4 * unit)
                    .strokeBorder(Ink.primary, lineWidth: 2 * unit)
                    .frame(width: 24 * unit, height: 42 * unit)
                    .offset(y: -4 * unit)
                Circle()
                    .strokeBorder(Ink.primary, lineWidth: 1.5 * unit)
                    .frame(width: 12 * unit * swell, height: 12 * unit * swell)
                    .offset(y: -6 * unit)
            }
            .frame(width: size, height: size)
        }
        .accessibilityHidden(true)
    }
}

/// A road running away, and you, a dot, driving up it.
struct RoadPictogram: View {
    var size: CGFloat = 84
    var period: Double = 3

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let unit = size / 84
            let t = reduceMotion ? 0.45 : (timeline.date.timeIntervalSinceReferenceDate / period).truncatingRemainder(dividingBy: 1)
            ZStack {
                Path { path in
                    path.move(to: CGPoint(x: 20 * unit, y: 70 * unit))
                    path.addLine(to: CGPoint(x: 36 * unit, y: 16 * unit))
                    path.move(to: CGPoint(x: 64 * unit, y: 70 * unit))
                    path.addLine(to: CGPoint(x: 48 * unit, y: 16 * unit))
                }
                .stroke(Ink.primary, style: StrokeStyle(lineWidth: 2 * unit, lineCap: .round))
                Path { path in
                    path.move(to: CGPoint(x: 42 * unit, y: 70 * unit))
                    path.addLine(to: CGPoint(x: 42 * unit, y: 16 * unit))
                }
                .stroke(Ink.guide, style: StrokeStyle(lineWidth: unit, dash: [3 * unit, 4 * unit]))
                // Offsets run from the middle: from near the foot of the road (y 68) to its far end (y 20).
                Circle()
                    .fill(Ink.primary)
                    .frame(width: (10 - 5 * t) * unit, height: (10 - 5 * t) * unit)
                    .offset(y: (26 - 48 * t) * unit)
                    .opacity(t > 0.85 ? (1 - t) / 0.15 : 1)
            }
            .frame(width: size, height: size)
        }
        .accessibilityHidden(true)
    }
}

/// Units: a dial with its needle, and the unit's letters beneath. The needle nudges when the
/// unit changes.
struct SpeedoPictogram: View {
    var unit: SpeedUnit
    var size: CGFloat = 84

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var nudges = 0

    var body: some View {
        let u = size / 84
        let angle = unit == .kilometresPerHour ? 30.0 : -20.0
        ZStack {
            Circle()
                .trim(from: 0.6, to: 1.4)
                .rotation(.degrees(0))
                .stroke(Ink.primary, style: StrokeStyle(lineWidth: 2 * u, lineCap: .round))
                .frame(width: 50 * u, height: 50 * u)
                .rotationEffect(.degrees(90))
            Capsule()
                .fill(Ink.primary)
                .frame(width: 2.5 * u, height: 20 * u)
                .offset(y: -10 * u)
                .rotationEffect(.degrees(angle))
                .keyframeAnimator(initialValue: 0.0, trigger: nudges) { content, extra in
                    content.rotationEffect(.degrees(extra))
                } keyframes: { _ in
                    KeyframeTrack {
                        SpringKeyframe(8, duration: 0.15)
                        SpringKeyframe(0, duration: 0.35)
                    }
                }
            Circle()
                .fill(Ink.primary)
                .frame(width: 6 * u, height: 6 * u)
            Text(unit == .kilometresPerHour ? "km" : "mi")
                .font(.system(size: 16 * u, weight: .bold, design: .rounded))
                .foregroundStyle(Ink.primary)
                .offset(y: 24 * u)
        }
        .frame(width: size, height: size)
        .animation(reduceMotion ? nil : .smooth(duration: 0.35), value: unit)
        .onChange(of: unit) { _, _ in
            if !reduceMotion { nudges += 1 }
        }
        .accessibilityHidden(true)
    }
}

/// Haptics: a phone, and two arcs each side of it while they are on, none when off.
struct HapticsPictogram: View {
    var on: Bool
    var size: CGFloat = 84

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shivers = 0

    var body: some View {
        let unit = size / 84
        ZStack {
            RoundedRectangle(cornerRadius: 4 * unit)
                .strokeBorder(Ink.primary, lineWidth: 2 * unit)
                .frame(width: 20 * unit, height: 34 * unit)
                .keyframeAnimator(initialValue: CGFloat(0), trigger: shivers) { content, x in
                    content.offset(x: x * unit)
                } keyframes: { _ in
                    KeyframeTrack {
                        LinearKeyframe(-3, duration: 0.05)
                        LinearKeyframe(3, duration: 0.07)
                        LinearKeyframe(-2, duration: 0.07)
                        LinearKeyframe(1.5, duration: 0.06)
                        LinearKeyframe(0, duration: 0.06)
                    }
                }
            HapticArcs()
                .stroke(Ink.primary, style: StrokeStyle(lineWidth: 2 * unit, lineCap: .round))
                .frame(width: size, height: size)
                .opacity(on ? 1 : 0)
                .scaleEffect(on || reduceMotion ? 1 : 0.85)
        }
        .frame(width: size, height: size)
        .animation(reduceMotion ? nil : .smooth(duration: 0.3), value: on)
        .onChange(of: on) { _, now in
            if now, !reduceMotion { shivers += 1 }
        }
        .accessibilityHidden(true)
    }
}

private struct HapticArcs: Shape {
    func path(in rect: CGRect) -> Path {
        let unit = rect.width / 84
        let centre = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()
        for radius in [19.0, 26.0] {
            for side in [0.0, 180.0] {
                let from = Angle.degrees(side - 26), to = Angle.degrees(side + 26)
                path.move(to: CGPoint(x: centre.x + radius * unit * cos(from.radians), y: centre.y + radius * unit * sin(from.radians)))
                path.addArc(center: centre, radius: radius * unit, startAngle: from, endAngle: to, clockwise: false)
            }
        }
        return path
    }
}

/// The view: the ring and its dot alone, or the ring with its compass ticks. Nudges on change.
struct ViewPictogram: View {
    var advanced: Bool
    var size: CGFloat = 84

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var nudges = 0

    var body: some View {
        let u = size / 84
        ZStack {
            Circle()
                .strokeBorder(Ink.primary, lineWidth: 2 * u)
                .frame(width: 56 * u, height: 56 * u)
            if advanced {
                Path { path in
                    for i in 0..<12 {
                        let a = Double(i) * 30 * .pi / 180
                        let inner = (i % 3 == 0 ? 20.0 : 24.0) * u
                        path.move(to: CGPoint(x: 42 * u + sin(a) * inner, y: 42 * u - cos(a) * inner))
                        path.addLine(to: CGPoint(x: 42 * u + sin(a) * 27 * u, y: 42 * u - cos(a) * 27 * u))
                    }
                }
                .stroke(Ink.primary, style: StrokeStyle(lineWidth: 1.5 * u, lineCap: .round))
            } else {
                Circle()
                    .stroke(Ink.guide, style: StrokeStyle(lineWidth: u, dash: [3 * u, 4 * u]))
                    .frame(width: 30 * u, height: 30 * u)
            }
            Circle()
                .fill(Ink.primary)
                .frame(width: 9 * u, height: 9 * u)
                .offset(x: 7 * u, y: -6 * u)
        }
        .frame(width: size, height: size)
        .keyframeAnimator(initialValue: 1.0, trigger: nudges) { content, scale in
            content.scaleEffect(scale)
        } keyframes: { _ in
            KeyframeTrack {
                SpringKeyframe(1.12, duration: 0.12)
                SpringKeyframe(1, duration: 0.3)
            }
        }
        .onChange(of: advanced) { _, _ in
            if !reduceMotion { nudges += 1 }
        }
        .accessibilityHidden(true)
    }
}

/// The clock: a face with two hands; the hands fade when it is off.
struct ClockPictogram: View {
    var on: Bool
    var size: CGFloat = 84

    var body: some View {
        let u = size / 84
        ZStack {
            Circle()
                .strokeBorder(Ink.primary, lineWidth: 2 * u)
                .frame(width: 52 * u, height: 52 * u)
            Path { path in
                path.move(to: CGPoint(x: 42 * u, y: 42 * u))
                path.addLine(to: CGPoint(x: 42 * u, y: 24 * u))
                path.move(to: CGPoint(x: 42 * u, y: 42 * u))
                path.addLine(to: CGPoint(x: 54 * u, y: 48 * u))
            }
            .stroke(Ink.primary, style: StrokeStyle(lineWidth: 2.5 * u, lineCap: .round))
            .opacity(on ? 1 : 0.3)
            Circle()
                .fill(Ink.primary)
                .frame(width: 5 * u, height: 5 * u)
        }
        .frame(width: size, height: size)
        .animation(.smooth(duration: 0.3), value: on)
        .accessibilityHidden(true)
    }
}

/// Level: a bubble level, its bubble in the middle when on and drifted when off.
struct LevelPictogram: View {
    var on: Bool
    var size: CGFloat = 84

    var body: some View {
        let u = size / 84
        ZStack {
            Capsule()
                .strokeBorder(Ink.primary, lineWidth: 2 * u)
                .frame(width: 56 * u, height: 20 * u)
            Path { path in
                for x in [36.0, 48.0] {
                    path.move(to: CGPoint(x: x * u, y: 30 * u))
                    path.addLine(to: CGPoint(x: x * u, y: 54 * u))
                }
            }
            .stroke(Ink.guide, lineWidth: 1.5 * u)
            Circle()
                .fill(Ink.primary)
                .frame(width: 12 * u, height: 12 * u)
                .offset(x: on ? 0 : 14 * u)
        }
        .frame(width: size, height: size)
        .animation(.smooth(duration: 0.35), value: on)
        .accessibilityHidden(true)
    }
}

/// Location off: the location arrow with a line through it.
struct LocationOffPictogram: View {
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: "location.slash")
            .font(.system(size: size * 0.55, weight: .medium))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Forward unsure: two arrows, one each way.
struct TwoWaysPictogram: View {
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: "arrow.up.arrow.down")
            .font(.system(size: size * 0.55, weight: .medium))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// No sensors: a phone with its motion waves crossed out.
struct SensorsOffPictogram: View {
    var size: CGFloat = 84

    var body: some View {
        let unit = size / 84
        ZStack {
            RoundedRectangle(cornerRadius: 4 * unit)
                .strokeBorder(Ink.primary, lineWidth: 2 * unit)
                .frame(width: 24 * unit, height: 42 * unit)
            Path { path in
                path.move(to: CGPoint(x: 20 * unit, y: 64 * unit))
                path.addLine(to: CGPoint(x: 64 * unit, y: 20 * unit))
            }
            .stroke(Ink.primary, style: StrokeStyle(lineWidth: 2.5 * unit, lineCap: .round))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
