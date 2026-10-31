import GyromagKit
import SwiftUI

/// A route as a line: metres on flat ground, scaled to fit. On the meter it is centred on the
/// car and turned heading-up; on a result it is north-up, fitted to its card, with a hollow
/// ring where it began and a dot where it ended.
struct RouteDrawing: View {
    let path: [PathPoint]
    /// Centred on the newest point and turned so this heading points up; nil fits the whole
    /// route north-up.
    var headingUp: Double?
    /// Metres from the centre to the edge at least, on the meter, so standing still is not a blob.
    var minimumReach: Double = 150
    var lineWidth: CGFloat = 2

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let local = Route.local(path)
            if local.count >= 2 {
                let fit = Self.fit(local, size: size, live: headingUp != nil, minimumReach: minimumReach)
                ZStack {
                    RouteShape(points: local, centre: fit.centre, scale: fit.scale)
                        .stroke(Ink.soft, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
                    if headingUp == nil, let first = local.first, let last = local.last {
                        Circle()
                            .strokeBorder(Ink.primary, lineWidth: 1.5)
                            .frame(width: 10, height: 10)
                            .position(x: size / 2 + (first.x - fit.centre.x) * fit.scale, y: size / 2 - (first.y - fit.centre.y) * fit.scale)
                        Circle()
                            .fill(Ink.primary)
                            .frame(width: 8, height: 8)
                            .position(x: size / 2 + (last.x - fit.centre.x) * fit.scale, y: size / 2 - (last.y - fit.centre.y) * fit.scale)
                    }
                }
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-(headingUp ?? 0)))
                .animation(headingUp == nil ? nil : .smooth(duration: 0.6), value: headingUp)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
        .accessibilityHidden(true)
    }

    /// Where the drawing is centred (metres) and how many points a metre is.
    static func fit(_ local: [(x: Double, y: Double)], size: CGFloat, live: Bool, minimumReach: Double) -> (centre: CGPoint, scale: CGFloat) {
        if live, let last = local.last {
            // The last minute and a half decides the scale; older road runs off the edge.
            var reach = 0.0
            for p in local.suffix(90) {
                let dx: Double = p.x - last.x
                let dy: Double = p.y - last.y
                reach = max(reach, (dx * dx + dy * dy).squareRoot())
            }
            let scale: CGFloat = size * 0.46 / CGFloat(max(reach, minimumReach))
            return (CGPoint(x: last.x, y: last.y), scale)
        }
        let xs = local.map(\.x), ys = local.map(\.y)
        let minX = xs.min() ?? 0, maxX = xs.max() ?? 0, minY = ys.min() ?? 0, maxY = ys.max() ?? 0
        let extent: Double = max(maxX - minX, maxY - minY, 50)
        let scale: CGFloat = size * 0.86 / CGFloat(extent)
        return (CGPoint(x: (minX + maxX) / 2, y: (minY + maxY) / 2), scale)
    }
}

/// The route as a path in points: east to the right, north up.
struct RouteShape: Shape {
    let points: [(x: Double, y: Double)]
    let centre: CGPoint
    let scale: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for (index, p) in points.enumerated() {
            let point = CGPoint(x: rect.midX + (p.x - centre.x) * scale, y: rect.midY - (p.y - centre.y) * scale)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }
}

/// A compass rose: a tick every thirty degrees, longer at the four points, N marked. Turned by
/// the caller so north stays north as the car turns.
struct CompassRose: View {
    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let r = size / 2
            ZStack {
                Path { path in
                    for i in 0..<36 {
                        let angle = Double(i) * 10 * .pi / 180
                        let long = i % 9 == 0, mid = i % 3 == 0
                        let inner = r - (long ? 16 : mid ? 10 : 5)
                        path.move(to: CGPoint(x: r + sin(angle) * inner, y: r - cos(angle) * inner))
                        path.addLine(to: CGPoint(x: r + sin(angle) * (r - 1), y: r - cos(angle) * (r - 1)))
                    }
                }
                .stroke(Ink.secondary, style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                Text("N")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Ink.primary)
                    .offset(y: -r + 28)
            }
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .accessibilityHidden(true)
    }
}

/// The looks in miniature, for the row in Settings. The chosen one nudges when it changes.
struct LookPictogram: View {
    var look: MeterLook
    var size: CGFloat = 84

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var nudges = 0

    var body: some View {
        let u = size / 84
        ZStack {
            Circle()
                .strokeBorder(Ink.primary, lineWidth: 2 * u)
                .frame(width: 56 * u, height: 56 * u)
            switch look {
            case .dot:
                Circle()
                    .stroke(Ink.guide, style: StrokeStyle(lineWidth: u, dash: [3 * u, 4 * u]))
                    .frame(width: 30 * u, height: 30 * u)
            case .trace:
                ForEach(0..<9, id: \.self) { i in
                    let angle = Double(i) * 0.8
                    let d = 6.0 + Double(i % 4) * 4.5
                    Circle()
                        .fill(Ink.primary.opacity(0.55))
                        .frame(width: 3.5 * u, height: 3.5 * u)
                        .offset(x: sin(angle) * d * u, y: cos(angle) * d * u)
                }
            case .compass:
                Path { path in
                    for i in 0..<12 {
                        let a = Double(i) * 30 * .pi / 180
                        let inner = (i % 3 == 0 ? 20.0 : 24.0) * u
                        path.move(to: CGPoint(x: 42 * u + sin(a) * inner, y: 42 * u - cos(a) * inner))
                        path.addLine(to: CGPoint(x: 42 * u + sin(a) * 27 * u, y: 42 * u - cos(a) * 27 * u))
                    }
                }
                .stroke(Ink.primary, style: StrokeStyle(lineWidth: 1.5 * u, lineCap: .round))
            case .route:
                Path { path in
                    path.move(to: CGPoint(x: 30 * u, y: 60 * u))
                    path.addCurve(to: CGPoint(x: 42 * u, y: 42 * u), control1: CGPoint(x: 30 * u, y: 48 * u), control2: CGPoint(x: 52 * u, y: 52 * u))
                    path.addCurve(to: CGPoint(x: 50 * u, y: 24 * u), control1: CGPoint(x: 32 * u, y: 32 * u), control2: CGPoint(x: 56 * u, y: 32 * u))
                }
                .stroke(Ink.primary, style: StrokeStyle(lineWidth: 2 * u, lineCap: .round, lineJoin: .round))
            }
            Circle()
                .fill(Ink.primary)
                .frame(width: 9 * u, height: 9 * u)
                .offset(x: look == .trace ? 0 : 7 * u, y: look == .trace ? 0 : -6 * u)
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
        .onChange(of: look) { _, _ in
            if !reduceMotion { nudges += 1 }
        }
        .accessibilityHidden(true)
    }
}
