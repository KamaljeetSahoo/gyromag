import Foundation

/// A route as metres on a flat ground, for drawing: east and north of its first point.
public enum Route {
    /// Metres per degree of latitude.
    public static let metresPerDegree = 111_320.0

    public static func local(_ path: [PathPoint]) -> [(x: Double, y: Double)] {
        guard let first = path.first else { return [] }
        let stretch = cos(first.latitude * .pi / 180)
        return path.map { p in
            ((p.longitude - first.longitude) * metresPerDegree * stretch, (p.latitude - first.latitude) * metresPerDegree)
        }
    }

    /// The shortest turn from one heading to another, in degrees, -180 to 180.
    public static func turn(from: Double, to: Double) -> Double {
        ((to - from + 540).truncatingRemainder(dividingBy: 360)) - 180
    }
}
