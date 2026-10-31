import Foundation

/// How speed reads.
public enum SpeedUnit: String, Sendable, CaseIterable {
    case kilometresPerHour
    case milesPerHour

    public var label: String {
        switch self {
        case .kilometresPerHour: return "km/h"
        case .milesPerHour: return "mph"
        }
    }

    public var distanceLabel: String {
        switch self {
        case .kilometresPerHour: return "km"
        case .milesPerHour: return "mi"
        }
    }

    public func speed(_ metresPerSecond: Double) -> Double {
        switch self {
        case .kilometresPerHour: return metresPerSecond * 3.6
        case .milesPerHour: return metresPerSecond / 0.44704
        }
    }

    public func distance(_ metres: Double) -> Double {
        switch self {
        case .kilometresPerHour: return metres / 1000
        case .milesPerHour: return metres / 1609.344
        }
    }

    /// The launch everyone quotes in this unit: 0–100 km/h, or 0–60 mph.
    public var launchTarget: Double {
        self == .kilometresPerHour ? Targets.kmh100 : Targets.mph60
    }

    public var launchTitle: String {
        self == .kilometresPerHour ? "0–100" : "0–60"
    }

    /// The short launch: 0–50 km/h, or 0–30 mph.
    public var shortLaunchTarget: Double {
        self == .kilometresPerHour ? Targets.kmh50 : Targets.mph30
    }

    public var shortLaunchTitle: String {
        self == .kilometresPerHour ? "0–50" : "0–30"
    }

    public var brakeTitle: String {
        self == .kilometresPerHour ? "100–0" : "60–0"
    }

    /// What this device uses.
    public static func device(_ locale: Locale = .current) -> SpeedUnit {
        locale.measurementSystem == .metric ? .kilometresPerHour : .milesPerHour
    }
}

/// The units setting: follow the device, or one of the two. Kept in UserDefaults under `key`.
public enum UnitChoice: String, CaseIterable, Sendable {
    case device
    case kilometres
    case miles

    public static let key = "GyromagUnits"

    public func resolved(_ locale: Locale = .current) -> SpeedUnit {
        switch self {
        case .device: return SpeedUnit.device(locale)
        case .kilometres: return .kilometresPerHour
        case .miles: return .milesPerHour
        }
    }

    public var title: String {
        switch self {
        case .device: return "This iPhone's"
        case .kilometres: return "km/h"
        case .miles: return "mph"
        }
    }

    public static func stored(in defaults: UserDefaults = .standard) -> UnitChoice {
        defaults.string(forKey: key).flatMap(UnitChoice.init(rawValue:)) ?? .device
    }
}

/// What the meter shows. Default is the ring, the dot and the speed, and nothing else. Advanced
/// adds the compass rose and the drive's trace to the ring, and four tiles of the person's own
/// choosing under it. Kept under `key`; the app opens in whichever was chosen last.
public enum ViewChoice: String, CaseIterable, Sendable {
    case standard
    case advanced

    public static let key = "GyromagView"

    public var title: String {
        switch self {
        case .standard: return "Default"
        case .advanced: return "Advanced"
        }
    }

    public var isAdvanced: Bool { self == .advanced }

    public static func stored(in defaults: UserDefaults = .standard) -> ViewChoice {
        defaults.string(forKey: key).flatMap(ViewChoice.init(rawValue:)) ?? .standard
    }
}

/// One tile of the Advanced view: what it shows. Four slots, each one of these or empty, kept
/// under `key` as their names joined by commas.
public enum Tile: String, CaseIterable, Sendable {
    case speed
    case acceleration
    case gForce
    case clock
    case peak
    case heading
    case elapsed
    case distance
    case figure
    case route

    public static let key = "GyromagTiles"
    public static let slots = 4
    public static let standard: [Tile?] = [.speed, .acceleration, .gForce, .clock]

    public var title: String {
        switch self {
        case .speed: return "Speed"
        case .acceleration: return "Acceleration"
        case .gForce: return "G-force"
        case .clock: return "Clock"
        case .peak: return "Peak g"
        case .heading: return "Heading"
        case .elapsed: return "Drive time"
        case .distance: return "Distance"
        case .figure: return "Last figure"
        case .route: return "Route"
        }
    }

    /// Four slots from what was kept: a missing or unknown name is an empty slot.
    public static func parse(_ raw: String?) -> [Tile?] {
        guard let raw, !raw.isEmpty else { return standard }
        var tiles = raw.split(separator: ",", omittingEmptySubsequences: false).map { Tile(rawValue: String($0)) }
        if tiles.count < slots { tiles += Array(repeating: nil, count: slots - tiles.count) }
        return Array(tiles.prefix(slots))
    }

    public static func encode(_ tiles: [Tile?]) -> String {
        tiles.prefix(slots).map { $0?.rawValue ?? "" }.joined(separator: ",")
    }
}

/// Whether taps play. Kept in UserDefaults under `key`; asked on every play.
public enum HapticsChoice: String, CaseIterable, Sendable {
    case on
    case off

    public static let key = "GyromagHaptics"

    public var isOn: Bool { self == .on }

    public init(on: Bool) {
        self = on ? .on : .off
    }

    public static func stored(in defaults: UserDefaults = .standard) -> HapticsChoice {
        defaults.string(forKey: key).flatMap(HapticsChoice.init(rawValue:)) ?? .on
    }
}
