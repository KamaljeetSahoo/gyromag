import CoreLocation
import Foundation
import GyromagKit
import Observation
import SwiftUI

/// What the screens say over the meter, when there is something to say.
struct Coach: Equatable {
    let symbol: String
    let text: String

    static func line(for r: Reading, locationDenied: Bool, advanced: Bool) -> Coach? {
        if r.mountMoving { return Coach(symbol: "hand.raised", text: Words.keepOnMount) }
        // Refused, the banner under the speed says so and how to allow it; nothing else is true.
        if locationDenied { return nil }
        if r.forward == .guess { return Coach(symbol: "car", text: r.atRest ? Words.driveOff : Words.findingForward) }
        if !r.speedKnown { return Coach(symbol: "location", text: Words.lookingForGPS) }
        if advanced, r.heading == nil { return Coach(symbol: "location.north.line", text: Words.headingUnknown) }
        return nil
    }
}

/// The app: the engine's reading thirty times a second, the drives kept, what is up.
@Observable
@MainActor
final class AppModel {
    var reading = Reading()
    /// The dot's last two seconds, (lateral, longitudinal), for its trail.
    var trail: [CGPoint] = []
    /// Every reading of the drive (or the last half minute), for the Trace look.
    var trace: [CGPoint] = []
    /// The heading as drawn: unwrapped, so a turn through north never spins the long way.
    var headingShown: Double = 0
    private var lastHeading: Double?
    var drives: [Drive] = []
    /// A drive just finished, shown full screen.
    var result: Drive?
    var showingDrives = false
    var showingSettings = false
    var showingIntro = false
    var locationDenied = false
    var hasSensors = true
    var isDemo = false
    /// The one line over the meter, held at least 1.5 s so it never flickers.
    var coach: Coach?
    /// The figure that just landed, shown for a few seconds.
    var landed: String?
    /// The last figure that landed, kept for the tile.
    var lastFigure: String?
    /// How often the phone has come to sit square, for the level's tap.
    var levelTaps = 0
    private var wasSquare = false
    var driveStarts = 0
    var driveStops = 0
    var deletions = 0
    var flips = 0

    let engine = DriveEngine()
    let store = DriveStore.inDocuments()

    private var feed: SensorFeed?
    private var ticker: Timer?
    private var coachSince: Date = .distantPast
    private var landedAt: Date = .distantPast
    private var lastMarks: [Mark] = []
    private var keptAt: Date = .distantPast
    /// Seconds between keeps of a running drive. A dead battery loses this much at most.
    static let keepEvery: TimeInterval = 5
    @ObservationIgnored private var units = Units()

    init() {
        drives = store.all()
    }

    // MARK: - Life

    /// Pick a feed and run. Called once the root view is up.
    func start() {
        guard feed == nil else { return }
        #if targetEnvironment(simulator)
        let useDemo = true
        #else
        let useDemo = Demo.isActive && Demo.screen != "nomotion" && !LiveFeed.hasSensors ? true : Demo.wantsDemoFeed
        #endif
        if useDemo {
            isDemo = true
            let demo = DemoFeed(engine: engine)
            feed = demo
        } else if LiveFeed.hasSensors {
            let live = LiveFeed(engine: engine)
            live.onAuthorization = { [weak self] status in
                self?.locationDenied = status == .denied || status == .restricted
            }
            feed = live
        } else {
            hasSensors = false
        }
        resume()
        if ticker == nil {
            ticker = Timer.scheduledTimer(withTimeInterval: 1 / 30, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.tick() }
            }
            UIDevice.current.beginGeneratingDeviceOrientationNotifications()
            NotificationCenter.default.addObserver(forName: UIDevice.orientationDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.orient(UIDevice.current.orientation) }
            }
            orient(UIDevice.current.orientation)
        }
    }

    /// Readings flow and the screen stays awake while the app is up.
    func resume() {
        feed?.start()
        UIApplication.shared.isIdleTimerDisabled = true
    }

    /// In the background, nothing runs unless a drive is being kept.
    func pause() {
        UIApplication.shared.isIdleTimerDisabled = false
        guard !reading.recording else { return }
        feed?.stop()
    }

    private func tick() {
        let r = engine.reading
        reading = r
        trail.append(CGPoint(x: r.g.lateral, y: r.g.longitudinal))
        if trail.count > 60 { trail.removeFirst(trail.count - 60) }
        trace.append(CGPoint(x: r.g.lateral, y: r.g.longitudinal))
        if !r.recording, trace.count > 900 { trace.removeFirst(trace.count - 900) }
        if let h = r.heading {
            if let last = lastHeading { headingShown += Route.turn(from: last, to: h) } else { headingShown = h }
            lastHeading = h
        }

        let now = Date()
        let wanted = Coach.line(for: r, locationDenied: locationDenied, advanced: ViewChoice.stored().isAdvanced)
        if wanted != coach, now.timeIntervalSince(coachSince) >= 1.5 {
            coach = wanted
            coachSince = now
        }
        if r.latestMarks != lastMarks {
            lastMarks = r.latestMarks
            if let line = Formatting.line(for: r.latestMarks, units.unit) {
                landed = line
                lastFigure = line
                landedAt = now
            }
        }
        if landed != nil, now.timeIntervalSince(landedAt) > 8 { landed = nil }
        if r.recording, now.timeIntervalSince(keptAt) >= Self.keepEvery { keep(at: now) }

        // The level: one tap as the phone comes to sit square, none while a hand holds it, and
        // not again until it has clearly left square.
        if let roll = r.roll, !r.mountMoving, UserDefaults.standard.object(forKey: "GyromagLevel") as? Bool ?? true {
            let off = DriveEngine.offSquare(roll)
            if !wasSquare, off < 0.7 {
                wasSquare = true
                levelTaps += 1
            } else if wasSquare, off > 2.5 {
                wasSquare = false
            }
        }
    }

    /// The phone turned in the hand or on its mount: the compass reads the way the driver faces.
    func orient(_ orientation: UIDeviceOrientation) {
        switch orientation {
        case .portrait: feed?.orient(.portrait)
        case .portraitUpsideDown: feed?.orient(.portraitUpsideDown)
        case .landscapeLeft: feed?.orient(.landscapeLeft)
        case .landscapeRight: feed?.orient(.landscapeRight)
        default: break
        }
    }

    /// Keep the running drive as it stands, so a dead battery or a killed app loses seconds, not
    /// the drive. The same file Stop will write.
    private func keep(at now: Date) {
        keptAt = now
        guard let drive = engine.snapshot(date: now) else { return }
        let store = store
        Task.detached(priority: .utility) { try? store.save(drive) }
    }

    // MARK: - The person

    func startDrive() {
        engine.start(at: ProcessInfo.processInfo.systemUptime)
        trace = []
        landed = nil
        lastFigure = nil
        driveStarts += 1
    }

    func stopDrive() {
        guard let drive = engine.stop() else { return }
        try? store.save(drive)
        drives.insert(drive, at: 0)
        result = drive
        driveStops += 1
    }

    func flipForward() {
        engine.flipForward()
        flips += 1
    }

    func rename(_ drive: Drive, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = drives.firstIndex(where: { $0.id == drive.id }) else { return }
        drives[index].name = trimmed
        try? store.save(drives[index])
        if result?.id == drive.id { result = drives[index] }
    }

    func delete(_ drive: Drive) {
        store.delete(drive)
        drives.removeAll { $0.id == drive.id }
        if result?.id == drive.id { result = nil }
        deletions += 1
    }

    /// The drive as CSV in a temporary file, for the share sheet.
    func csvFile(for drive: Drive) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(Formatting.fileName(drive.name)).csv")
        do {
            try DriveStore.csv(drive).write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    /// The scripted drive without its GPS, for the screen where speed was refused.
    func demoWithoutFixes() {
        guard let demo = feed as? DemoFeed else { return }
        demo.sendsFixes = false
        demo.start()
    }

    /// The row in Settings' Technical details: how many drives, and where.
    var driveFolderName: String { store.folder.lastPathComponent }
}
