import Foundation

/// How figures read, the same everywhere.
public enum Formatting {
    /// "Today, 14:05", "Yesterday, 09:12", or "Sun 27 Sep".
    public static func when(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        if calendar.isDate(date, inSameDayAs: now) { return "Today, \(time)" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return "Yesterday, \(time)"
        }
        return date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    /// "42 s", "3 min 5 s", "1 h 12 min".
    public static func duration(_ seconds: Double) -> String {
        let whole = Int(seconds.rounded())
        if whole < 60 { return "\(whole) s" }
        if whole < 3600 { return "\(whole / 60) min \(whole % 60) s" }
        return "\(whole / 3600) h \(whole % 3600 / 60) min"
    }

    /// "1:24", for a clock that runs.
    public static func clock(_ seconds: Double) -> String {
        let whole = max(0, Int(seconds))
        return whole < 3600
            ? String(format: "%d:%02d", whole / 60, whole % 60)
            : String(format: "%d:%02d:%02d", whole / 3600, whole % 3600 / 60, whole % 60)
    }

    /// "142": a speed, whole.
    public static func speed(_ metresPerSecond: Double, _ unit: SpeedUnit) -> String {
        String(Int(unit.speed(metresPerSecond).rounded()))
    }

    /// "0.92 g".
    public static func g(_ value: Double) -> String {
        String(format: "%.2f g", value)
    }

    /// "7.8 s", to a tenth.
    public static func seconds(_ value: Double) -> String {
        String(format: "%.1f s", value)
    }

    /// "12.4 km", "0.8 mi", or "640 m" when short.
    public static func distance(_ metres: Double, _ unit: SpeedUnit) -> String {
        if unit == .kilometresPerHour && metres < 1000 { return "\(Int(metres.rounded())) m" }
        if unit == .milesPerHour && metres < 160 { return "\(Int((metres / 0.3048).rounded())) ft" }
        return String(format: "%.1f %@", unit.distance(metres), unit.distanceLabel)
    }

    /// "38 m", "125 ft": a stopping distance.
    public static func shortDistance(_ metres: Double, _ unit: SpeedUnit) -> String {
        unit == .kilometresPerHour ? "\(Int(metres.rounded())) m" : "\(Int((metres / 0.3048).rounded())) ft"
    }

    /// The line a figure makes in a unit: "0–100 in 7.8 s", "¼ mile in 13.2 s", "100–0 in 38 m".
    /// Nil when the figure belongs to the other unit (0–60 mph on a km/h phone).
    public static func line(for mark: Mark, _ unit: SpeedUnit) -> String? {
        switch mark.kind {
        case .launchToSpeed:
            if abs(mark.target - unit.launchTarget) < 0.01 { return "\(unit.launchTitle) in \(seconds(mark.seconds))" }
            if abs(mark.target - unit.shortLaunchTarget) < 0.01 { return "\(unit.shortLaunchTitle) in \(seconds(mark.seconds))" }
            return nil
        case .launchToDistance:
            let name = abs(mark.target - Targets.quarterMile) < 0.01 ? "¼ mile" : "⅛ mile"
            return "\(name) in \(seconds(mark.seconds))"
        case .brakeToStop:
            let brake = unit == .kilometresPerHour ? Targets.kmh100 : Targets.mph60
            guard abs(mark.target - brake) < 0.01 else { return nil }
            return "\(unit.brakeTitle) in \(shortDistance(mark.metres, unit))"
        }
    }

    /// The first of a batch that reads in this unit.
    public static func line(for marks: [Mark], _ unit: SpeedUnit) -> String? {
        marks.lazy.compactMap { line(for: $0, unit) }.first
    }

    /// A name safe as a file name: no slashes or colons, never empty.
    public static func fileName(_ name: String) -> String {
        let cleaned = name.components(separatedBy: CharacterSet(charactersIn: "/:\\")).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "Drive" : cleaned
    }
}
