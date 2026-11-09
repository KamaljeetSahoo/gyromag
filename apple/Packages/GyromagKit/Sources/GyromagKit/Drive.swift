import Foundation

/// One point of a drive's trace, ten a second: when (seconds from the start), the pull in the
/// car's frame, the speed and whether a GPS fix stood behind it.
public struct DriveSample: Equatable, Codable, Sendable {
    public var t: Double
    public var longitudinal: Double
    public var lateral: Double
    public var speed: Double
    public var speedKnown: Bool

    public init(t: Double, longitudinal: Double, lateral: Double, speed: Double, speedKnown: Bool) {
        self.t = t
        self.longitudinal = longitudinal
        self.lateral = lateral
        self.speed = speed
        self.speedKnown = speedKnown
    }
}

/// Where the car was at one fix: seconds from the start, degrees, and the speed then. The
/// drive's route, one point a second.
public struct PathPoint: Equatable, Codable, Sendable {
    public var t: Double
    public var latitude: Double
    public var longitude: Double
    public var speed: Double

    public init(t: Double, latitude: Double, longitude: Double, speed: Double) {
        self.t = t
        self.latitude = latitude
        self.longitude = longitude
        self.speed = speed
    }
}

/// What a drive came to. Accumulated at the sensor's full rate while it runs.
public struct DriveStats: Equatable, Codable, Sendable {
    /// m/s.
    public var topSpeed: Double = 0
    /// g, the hardest pull forward.
    public var peakAcceleration: Double = 0
    /// g, the hardest stop, as a positive number.
    public var peakBraking: Double = 0
    /// g, the hardest bend either way.
    public var peakLateral: Double = 0
    /// Where the hardest horizontal pull was, for the trace's marker.
    public var peakPoint: CarG = .zero
    /// m.
    public var distance: Double = 0
    /// s.
    public var duration: Double = 0
    /// Launch and braking figures, best per target.
    public var marks: [Mark] = []
    /// Samples with a fresh GPS fix behind them, over all samples.
    public var speedKnownShare: Double = 0
    /// Whether forward was learned from driving by the end, or still the mount's guess.
    public var forwardConfirmed = false
    /// Mean reported GPS speed accuracy, m/s; nil without a fix.
    public var meanSpeedAccuracy: Double?

    public init() {}

    /// Speed was trusted most of the time.
    public var speedReliable: Bool { speedKnownShare >= 0.85 }

    public func mark(_ kind: Mark.Kind, target: Double) -> Mark? {
        marks.first { $0.kind == kind && abs($0.target - target) < 0.01 }
    }

    /// Keeps the better of two figures for the same thing: the quicker launch, the shorter stop.
    mutating func merge(_ mark: Mark) {
        if let index = marks.firstIndex(where: { $0.kind == mark.kind && abs($0.target - mark.target) < 0.01 }) {
            let old = marks[index]
            let better = mark.kind == .brakeToStop ? mark.metres < old.metres : mark.seconds < old.seconds
            if better { marks[index] = mark }
        } else {
            marks.append(mark)
        }
    }
}

/// A drive as kept on the phone: a JSON file in Documents/Drives.
public struct Drive: Equatable, Codable, Identifiable, Sendable, Hashable {
    public var id: UUID
    public var name: String
    public var started: Date
    public var ended: Date
    public var samples: [DriveSample]
    public var stats: DriveStats
    /// The route, one point per fix; empty when the phone had no place to give.
    public var path: [PathPoint]

    public init(id: UUID = UUID(), name: String, started: Date, ended: Date, samples: [DriveSample], stats: DriveStats, path: [PathPoint] = []) {
        self.id = id
        self.name = name
        self.started = started
        self.ended = ended
        self.samples = samples
        self.stats = stats
        self.path = path
    }

    // Drives kept before the route was, read back without one.
    private enum CodingKeys: String, CodingKey { case id, name, started, ended, samples, stats, path }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        started = try c.decode(Date.self, forKey: .started)
        ended = try c.decode(Date.self, forKey: .ended)
        samples = try c.decode([DriveSample].self, forKey: .samples)
        stats = try c.decode(DriveStats.self, forKey: .stats)
        path = try c.decodeIfPresent([PathPoint].self, forKey: .path) ?? []
    }

    public static func == (lhs: Drive, rhs: Drive) -> Bool { lhs.id == rhs.id && lhs.name == rhs.name && lhs.ended == rhs.ended }
    public func hash(into hasher: inout Hasher) { hasher.combine(id) }

    /// "Morning drive", "Evening drive": named by when it began.
    public static func defaultName(for date: Date, calendar: Calendar = .current) -> String {
        switch calendar.component(.hour, from: date) {
        case 5..<12: return "Morning drive"
        case 12..<17: return "Afternoon drive"
        case 17..<22: return "Evening drive"
        default: return "Night drive"
        }
    }
}

/// Gathers a drive while it runs: the trace at ten a second, the figures at full rate.
public struct DriveRecorder: Equatable, Sendable {
    /// Fixed from the first sample, so a drive kept while it runs and the drive kept at Stop
    /// are one file.
    public let id = UUID()
    public let startedAt: Double
    public let started: Date
    public private(set) var samples: [DriveSample] = []
    public private(set) var stats = DriveStats()
    public private(set) var path: [PathPoint] = []

    private var nextStore: Double?
    private var knownCount = 0
    private var count = 0
    private var accuracySum: Double = 0
    private var accuracyCount = 0
    private var distanceAtStart: Double?
    private var peakHorizontal: Double = 0

    public init(startedAt: Double, started: Date) {
        self.startedAt = startedAt
        self.started = started
    }

    public mutating func add(t: Double, g: CarG, speed: Double, speedKnown: Bool, distance: Double) {
        if distanceAtStart == nil { distanceAtStart = distance }
        count += 1
        if speedKnown { knownCount += 1 }
        stats.duration = t - startedAt
        stats.distance = distance - (distanceAtStart ?? distance)
        if speedKnown || speed > stats.topSpeed { stats.topSpeed = max(stats.topSpeed, speed) }
        stats.peakAcceleration = max(stats.peakAcceleration, g.longitudinal)
        stats.peakBraking = max(stats.peakBraking, -g.longitudinal)
        stats.peakLateral = max(stats.peakLateral, abs(g.lateral))
        if g.horizontal > peakHorizontal {
            peakHorizontal = g.horizontal
            stats.peakPoint = g
        }
        stats.speedKnownShare = count > 0 ? Double(knownCount) / Double(count) : 0
        if t >= nextStore ?? t {
            nextStore = (nextStore ?? t) + 0.1
            samples.append(DriveSample(t: t - startedAt, longitudinal: g.longitudinal, lateral: g.lateral, speed: speed, speedKnown: speedKnown))
        }
    }

    public mutating func fix(_ fix: LocationFix) {
        if fix.accuracy >= 0 {
            accuracySum += fix.accuracy
            accuracyCount += 1
            stats.meanSpeedAccuracy = accuracySum / Double(accuracyCount)
        }
        if let latitude = fix.latitude, let longitude = fix.longitude {
            path.append(PathPoint(t: fix.t - startedAt, latitude: latitude, longitude: longitude, speed: max(0, fix.speed)))
        }
    }

    public mutating func mark(_ mark: Mark) {
        stats.merge(mark)
    }

    public mutating func forward(confirmed: Bool) {
        stats.forwardConfirmed = confirmed
    }

    public func finish(at ended: Date) -> Drive {
        Drive(id: id, name: Drive.defaultName(for: started), started: started, ended: ended, samples: samples, stats: stats, path: path)
    }
}
