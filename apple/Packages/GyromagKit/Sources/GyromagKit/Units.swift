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

/// How the meter is drawn: the dot alone, the drive's trace gathering under it, a compass rose
/// turning with the car, or the road just driven under the ring. Kept under `key`.
public enum MeterLook: String, CaseIterable, Sendable {
    case dot
    case trace
    case compass
    case route

    public static let key = "GyromagLook"

    public var title: String {
        switch self {
        case .dot: return "Dot"
        case .trace: return "Trace"
        case .compass: return "Compass"
        case .route: return "Route"
        }
    }

    public static func stored(in defaults: UserDefaults = .standard) -> MeterLook {
        defaults.string(forKey: key).flatMap(MeterLook.init(rawValue:)) ?? .dot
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
