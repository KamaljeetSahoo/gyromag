import Foundation

/// Drives on disk: one JSON file each in Documents/Drives, newest first. Nothing leaves the
/// phone; the Files app shows the folder.
public struct DriveStore: Sendable {
    public let folder: URL

    public init(folder: URL) {
        self.folder = folder
    }

    /// The app's own folder in Documents.
    public static func inDocuments() -> DriveStore {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return DriveStore(folder: documents.appendingPathComponent("Drives", isDirectory: true))
    }

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    public func url(for id: UUID) -> URL {
        folder.appendingPathComponent(id.uuidString).appendingPathExtension("json")
    }

    public func all() -> [Drive] {
        guard let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else { return [] }
        return files
            .filter { $0.pathExtension == "json" }
            .compactMap { try? Self.decoder.decode(Drive.self, from: Data(contentsOf: $0)) }
            .sorted { $0.started > $1.started }
    }

    public func save(_ drive: Drive) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let data = try Self.encoder.encode(drive)
        try data.write(to: url(for: drive.id), options: .atomic)
    }

    public func delete(_ drive: Drive) {
        try? FileManager.default.removeItem(at: url(for: drive.id))
    }

    /// The drive's trace as CSV, for the share sheet.
    public static func csv(_ drive: Drive) -> String {
        var lines = ["time_s,longitudinal_g,lateral_g,speed_mps,speed_known"]
        lines.reserveCapacity(drive.samples.count + 1)
        for s in drive.samples {
            lines.append(String(format: "%.1f,%.3f,%.3f,%.2f,%d", s.t, s.longitudinal, s.lateral, s.speed, s.speedKnown ? 1 : 0))
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
