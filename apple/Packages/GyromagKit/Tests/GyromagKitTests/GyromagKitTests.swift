import XCTest
import simd
@testable import GyromagKit

final class CarFrameTests: XCTestCase {
    /// Upright phone, screen to the driver: a true pull forward reads as forward, a right bend as
    /// right, whichever way Core Motion's sign goes.
    func testUprightPhoneResolvesPullsFromTheMountGuess() {
        let demo = DemoDrive()
        let guess = MountGuess.forward(gravity: demo.gravity)
        let frame = CarFrame(gravity: demo.gravity, forward: guess)!
        let forward = frame.resolve(demo.sample(at: 0, lon: 0.4, lat: 0, speed: 0, noise: 0).userAcceleration)
        XCTAssertEqual(forward.longitudinal, 0.4, accuracy: 0.001)
        XCTAssertEqual(forward.lateral, 0, accuracy: 0.001)
        let right = frame.resolve(demo.sample(at: 0, lon: 0, lat: 0.5, speed: 0, noise: 0).userAcceleration)
        XCTAssertEqual(right.lateral, 0.5, accuracy: 0.001)
        XCTAssertEqual(right.longitudinal, 0, accuracy: 0.001)
    }

    func testFlatPhoneGuessesTheTopAsForward() {
        let gravity = Vec3(0, 0, -1)
        let guess = MountGuess.forward(gravity: gravity)
        XCTAssertEqual(simd_length(guess), 1, accuracy: 0.001)
        XCTAssertEqual(abs(guess.y), 1, accuracy: 0.001)
    }

    func testFrameFailsWhileGravityIsUnsettled() {
        XCTAssertNil(CarFrame(gravity: Vec3(0, 0, 0), forward: Vec3(0, 0, 1)))
    }
}

final class ForwardFinderTests: XCTestCase {
    func testConfirmsAfterClearAccelerationAndFlipsOnDemand() {
        var finder = ForwardFinder(guess: Vec3(1, 0, 0))
        // The reading points along -x while the GPS speed climbs: forward is -x.
        for _ in 0..<100 {
            finder.observe(horizontal: Vec3(-0.2, 0.01, 0), speedTrend: 2, dt: 0.02)
        }
        XCTAssertTrue(finder.confirmed)
        XCTAssertEqual(finder.forward.x, -1, accuracy: 0.01)
        finder.flip()
        XCTAssertEqual(finder.forward.x, 1, accuracy: 0.01)
    }

    func testIgnoresVibrationAndSteadySpeed() {
        var finder = ForwardFinder(guess: Vec3(1, 0, 0))
        for _ in 0..<500 {
            finder.observe(horizontal: Vec3(0.03, 0.03, 0), speedTrend: 2, dt: 0.02)
            finder.observe(horizontal: Vec3(0.5, 0, 0), speedTrend: 0.1, dt: 0.02)
        }
        XCTAssertFalse(finder.confirmed)
    }
}

final class EngineTests: XCTestCase {
    func testDemoDriveProducesAWholeDrive() {
        let engine = DriveEngine()
        let demo = DemoDrive()
        engine.start(at: 1000)
        demo.run(through: engine, from: 1000)
        let drive = engine.stop()!
        XCTAssertEqual(drive.stats.topSpeed * 3.6, 108, accuracy: 6)
        XCTAssertTrue(drive.stats.forwardConfirmed)
        XCTAssertEqual(drive.stats.peakAcceleration, 0.35, accuracy: 0.06)
        XCTAssertEqual(drive.stats.peakBraking, 0.9, accuracy: 0.1)
        XCTAssertEqual(drive.stats.peakLateral, 0.6, accuracy: 0.08)
        XCTAssertGreaterThan(drive.stats.speedKnownShare, 0.9)
        XCTAssertEqual(drive.samples.count, Int(demo.duration * 10), accuracy: 5)
        // 0.35 g to 100 km/h takes 27.8 m/s ÷ 3.43 m/s² = 8.1 s.
        let hundred = drive.stats.mark(.launchToSpeed, target: Targets.kmh100)
        XCTAssertNotNil(hundred)
        XCTAssertEqual(hundred?.seconds ?? 0, 8.1, accuracy: 0.6)
        let fifty = drive.stats.mark(.launchToSpeed, target: Targets.kmh50)
        XCTAssertEqual(fifty?.seconds ?? 0, 4.05, accuracy: 0.5)
        // 0.9 g from 100 km/h: v²/2a = 27.8² / (2 × 8.8) = 44 m.
        let stop = drive.stats.mark(.brakeToStop, target: Targets.kmh100)
        XCTAssertNotNil(stop)
        XCTAssertEqual(stop?.metres ?? 0, 44, accuracy: 12)
        XCTAssertNotNil(drive.stats.mark(.brakeToStop, target: Targets.mph60))
        XCTAssertEqual(drive.path.count, Int(demo.duration), accuracy: 7, "one a second, less the fixes dropped standing still")
        XCTAssertGreaterThan(Route.local(drive.path).last?.y ?? 0, 200, "the car drove north-ish for a few hundred metres")
        XCTAssertEqual(engine.reading.latestMarks.count, 2)
    }

    func testReadingLeansTheWayTheCarPulls() {
        let engine = DriveEngine()
        let demo = DemoDrive(legs: [DemoDrive.Leg(2, lon: 0), DemoDrive.Leg(4, lon: 0.3)])
        // Stopped mid-pull, before the leg eases out.
        demo.run(through: engine, from: 0, seconds: 4)
        let reading = engine.reading
        XCTAssertEqual(reading.g.longitudinal, 0.3, accuracy: 0.05)
        XCTAssertFalse(reading.atRest)
        XCTAssertTrue(reading.speedKnown)
    }

    func testHeadingAndRouteFollowTheFixes() {
        let engine = DriveEngine()
        engine.location(LocationFix(t: 0, speed: 0, accuracy: 1, latitude: 51.5, longitude: -0.1, course: 90))
        XCTAssertNil(engine.reading.heading, "standing still, the course means nothing")
        engine.location(LocationFix(t: 1, speed: 10, accuracy: 1, latitude: 51.5, longitude: -0.0999, course: 92))
        XCTAssertEqual(engine.reading.heading ?? 0, 92, accuracy: 0.01)
        XCTAssertEqual(engine.reading.route.count, 2)
        let local = Route.local(engine.reading.route)
        XCTAssertEqual(local[1].x, 6.9, accuracy: 0.2)
        XCTAssertEqual(Route.turn(from: 350, to: 10), 20, accuracy: 0.001)
        XCTAssertEqual(Route.turn(from: 10, to: 350), -20, accuracy: 0.001)
        XCTAssertEqual(ViewChoice.stored(in: UserDefaults(suiteName: "gyromag-test-\(UUID())")!), .standard)
        XCTAssertEqual(Tile.parse(nil), Tile.standard)
        XCTAssertEqual(Tile.parse("speed,,route,bogus"), [.speed, nil, .route, nil])
        XCTAssertEqual(Tile.encode([.clock, nil, .heading, .peak]), "clock,,heading,peak")
    }

    func testCompassTurnsAtOnceAndTheRoadCorrectsIt() {
        let engine = DriveEngine()
        engine.heading(100)
        XCTAssertEqual(engine.reading.heading ?? -1, 100, accuracy: 0.01, "the compass speaks before any drive")
        engine.heading(130)
        XCTAssertEqual(engine.reading.heading ?? -1, 130, accuracy: 0.01)
        // Driving east by GPS while the compass says 102: the compass is 12° off in the car.
        engine.heading(102)
        engine.location(LocationFix(t: 0, speed: 10, accuracy: 1, latitude: 0, longitude: 0, course: 90))
        engine.location(LocationFix(t: 1, speed: 10, accuracy: 1, latitude: 0, longitude: 0.0001, course: 90))
        XCTAssertEqual(engine.reading.heading ?? -1, 90, accuracy: 3)
        // Turned in the hand afterwards, the correction holds and the rose follows at once.
        engine.heading(12)
        XCTAssertEqual(engine.reading.heading ?? -1, 0, accuracy: 3)
        engine.heading(350)
        XCTAssertEqual(engine.reading.heading ?? -1, 338, accuracy: 3)
    }

    func testNoDriveWithoutStart() {
        let engine = DriveEngine()
        DemoDrive().run(through: engine, from: 0)
        XCTAssertNil(engine.stop())
    }

    func testRollReadsTheLevel() {
        XCTAssertEqual(DriveEngine.roll(of: Vec3(0, -1, 0)) ?? -1, 0, accuracy: 0.01, "upright")
        XCTAssertEqual(DriveEngine.roll(of: Vec3(1, 0, 0)) ?? -1, 90, accuracy: 0.01, "on its side")
        XCTAssertEqual(DriveEngine.roll(of: Vec3(0.1, -0.99, 0)) ?? -1, 5.77, accuracy: 0.1)
        XCTAssertNil(DriveEngine.roll(of: Vec3(0, 0, -1)), "flat says nothing about level")
        XCTAssertEqual(DriveEngine.offSquare(92), 2, accuracy: 0.001)
        XCTAssertEqual(DriveEngine.offSquare(358.5), 1.5, accuracy: 0.001)
        XCTAssertEqual(DriveEngine.offSquare(45), 45, accuracy: 0.001)
    }

    func testAHandOnThePhoneIsNoticed() {
        let engine = DriveEngine()
        let demo = DemoDrive()
        var s = demo.sample(at: 0, lon: 0, lat: 0, speed: 0)
        s.rotationRate = Vec3(3, 0, 0)
        engine.motion(s)
        XCTAssertTrue(engine.reading.mountMoving)
        engine.motion(demo.sample(at: 2, lon: 0, lat: 0, speed: 0))
        XCTAssertFalse(engine.reading.mountMoving)
    }
}

final class TimingTests: XCTestCase {
    func testLaunchOnlyCountsFromAStandstill() {
        var timer = LaunchTimer()
        // Already rolling at 20 m/s: no mark.
        for i in 0..<100 {
            timer.observe(t: Double(i) * 0.02, speed: 20 + Double(i) * 0.1, distance: Double(i), atRest: false)
        }
        XCTAssertTrue(timer.marks.isEmpty)
        // Now from rest, 3 m/s² up.
        timer.observe(t: 10, speed: 0, distance: 100, atRest: true)
        var speed = 0.0, distance = 100.0, t = 10.0
        while speed < 30 || distance < 320 {
            t += 0.02
            speed += 3 * 0.02
            distance += speed * 0.02
            timer.observe(t: t, speed: speed, distance: distance, atRest: false)
        }
        let hundred = timer.marks.first { $0.kind == .launchToSpeed && abs($0.target - Targets.kmh100) < 0.01 }
        // (27.78 − 0.28) / 3 = 9.17 s after rolling.
        XCTAssertEqual(hundred?.seconds ?? 0, 9.17, accuracy: 0.05)
        XCTAssertNotNil(timer.marks.first { $0.kind == .launchToDistance && abs($0.target - Targets.eighthMile) < 0.01 })
    }

    func testBrakingDistanceFromAHundred() {
        var timer = BrakingTimer()
        var speed = 30.0, distance = 0.0, t = 0.0
        timer.observe(t: t, speed: speed, distance: distance, atRest: false)
        while speed > 0 {
            t += 0.02
            speed = max(0, speed - 8 * 0.02)
            distance += speed * 0.02
            timer.observe(t: t, speed: speed, distance: distance, atRest: speed == 0)
        }
        timer.observe(t: t + 1, speed: 0, distance: distance, atRest: true)
        let stop = timer.marks.first { abs($0.target - Targets.kmh100) < 0.01 }
        // 27.78² / 16 = 48.2 m.
        XCTAssertEqual(stop?.metres ?? 0, 48.2, accuracy: 1.5)
    }
}

final class StoreTests: XCTestCase {
    func testSaveListDeleteAndCSV() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = DriveStore(folder: folder)
        XCTAssertTrue(store.all().isEmpty)
        var recorder = DriveRecorder(startedAt: 0, started: Date())
        recorder.add(t: 0, g: CarG(longitudinal: 0.2, lateral: 0.1), speed: 3, speedKnown: true, distance: 0)
        recorder.add(t: 0.1, g: CarG(longitudinal: 0.3, lateral: -0.1), speed: 4, speedKnown: true, distance: 0.4)
        recorder.fix(LocationFix(t: 0.1, speed: 4, accuracy: 0.8, latitude: 51.5, longitude: -0.12))
        let drive = recorder.finish(at: Date())
        try store.save(drive)
        XCTAssertEqual(store.all().map(\.id), [drive.id])
        XCTAssertEqual(store.all().first?.path.first?.latitude, 51.5)
        let csv = DriveStore.csv(drive)
        XCTAssertTrue(csv.hasPrefix("time_s,longitudinal_g,lateral_g,speed_mps,speed_known\n0.0,0.200,0.100,3.00,1\n"))
        store.delete(drive)
        XCTAssertTrue(store.all().isEmpty)
    }

    func testDefaultNamesFollowTheClock() {
        var parts = DateComponents(); parts.year = 2026; parts.month = 11; parts.day = 1; parts.hour = 18
        let evening = Calendar.current.date(from: parts)!
        XCTAssertEqual(Drive.defaultName(for: evening), "Evening drive")
    }
}

final class UnitsAndWordsTests: XCTestCase {
    func testUnitsResolve() {
        XCTAssertEqual(UnitChoice.kilometres.resolved(), .kilometresPerHour)
        XCTAssertEqual(UnitChoice.miles.resolved(), .milesPerHour)
        XCTAssertEqual(UnitChoice.device.resolved(Locale(identifier: "en_US")), .milesPerHour)
        XCTAssertEqual(UnitChoice.device.resolved(Locale(identifier: "de_DE")), .kilometresPerHour)
        XCTAssertEqual(Formatting.speed(27.78, .kilometresPerHour), "100")
        XCTAssertEqual(Formatting.speed(26.82, .milesPerHour), "60")
        XCTAssertEqual(Formatting.g(0.9234), "0.92 g")
        XCTAssertEqual(Formatting.seconds(7.84), "7.8 s")
        XCTAssertEqual(Formatting.clock(84), "1:24")
        XCTAssertEqual(Formatting.distance(640, .kilometresPerHour), "640 m")
        XCTAssertEqual(Formatting.distance(12_400, .kilometresPerHour), "12.4 km")
        let hundred = Mark(kind: .launchToSpeed, target: Targets.kmh100, seconds: 7.84)
        XCTAssertEqual(Formatting.line(for: hundred, .kilometresPerHour), "0–100 in 7.8 s")
        XCTAssertNil(Formatting.line(for: hundred, .milesPerHour))
        let stops = [Mark(kind: .brakeToStop, target: Targets.kmh100, metres: 38.2), Mark(kind: .brakeToStop, target: Targets.mph60, metres: 35.1)]
        XCTAssertEqual(Formatting.line(for: stops, .kilometresPerHour), "100–0 in 38 m")
        XCTAssertEqual(Formatting.line(for: stops, .milesPerHour), "60–0 in 115 ft")
        XCTAssertEqual(Formatting.line(for: Mark(kind: .launchToDistance, target: Targets.quarterMile, seconds: 13.21), .milesPerHour), "¼ mile in 13.2 s")
    }

    func testEveryLineIsSevenWordsOrFewer() {
        for line in Words.all {
            let words = line.split(whereSeparator: { $0 == " " }).count
            XCTAssertLessThanOrEqual(words, 7, "\"\(line)\" is \(words) words")
        }
    }
}

final class UnsureForwardTests: XCTestCase {
    /// A pull along an unknown forward is not speed: the fuser rides the GPS instead, running on
    /// along its trend between fixes.
    func testFuserRidesTheGPSWhileForwardIsUnsure() {
        var fuser = SpeedFuser()
        var t = 0.0
        var lastFix = -1.0
        while t < 10 {
            let gps = min(3 * t, 20)
            if t - lastFix >= 1 {
                fuser.fix(speed: gps, accuracy: 0.8, at: t, trusted: false)
                lastFix = t
            }
            // A bogus 0.5 g pull, as a phone turned in the hand would give.
            fuser.advance(longitudinalG: 0.5, horizontalG: 0.5, dt: 0.02, at: t, trusted: false)
            t += 0.02
        }
        XCTAssertEqual(fuser.speed, 20, accuracy: 1.0)
        XCTAssertFalse(fuser.atRest)
        var trusted = SpeedFuser()
        for i in 0..<500 { trusted.advance(longitudinalG: 0.5, horizontalG: 0.5, dt: 0.02, at: Double(i) * 0.02) }
        XCTAssertGreaterThan(trusted.speed, 40, "trusted, the same pull would have run away")
    }

    /// A phone held in a hand on a bike: the pull's direction wanders, so forward is never found
    /// and the speed stays with the GPS instead of running away.
    func testHandHeldPhoneKeepsSpeedHonest() {
        let engine = DriveEngine()
        engine.start(at: 0)
        var t = 0.0
        var lastFix = -1.0
        var gpsTop = 0.0
        while t < 30 {
            let v = t < 8 ? 3 * t : (t < 20 ? 24 : max(0, 24 - 4 * (t - 20)))
            let a = t < 8 ? 3 / SpeedFuser.g : (t < 20 || v == 0 ? 0 : -4 / SpeedFuser.g)
            if t - lastFix >= 1 {
                engine.location(LocationFix(t: t, speed: v, accuracy: 0.8, latitude: 12.9, longitude: 77.6, course: 10))
                lastFix = t
                gpsTop = max(gpsTop, v)
            }
            // The pull of `a` g, pointing somewhere that turns at 1.2 rad/s in the road's plane.
            let angle = t * 1.2
            let reading = Convention.measured(Vec3(sin(angle), 0, cos(angle)) * a)
            engine.motion(MotionSample(t: t, gravity: Vec3(0, -1, 0), userAcceleration: reading, rotationRate: .zero))
            t += 0.02
            if t > 19.9, t < 19.95 {
                XCTAssertEqual(engine.reading.speed, 24, accuracy: 1.5, "cruising, the speed is the GPS's")
            }
        }
        let drive = engine.stop()!
        XCTAssertEqual(engine.reading.forward, .guess)
        XCTAssertFalse(drive.stats.forwardConfirmed)
        XCTAssertLessThan(drive.stats.topSpeed, gpsTop + 2, "the recorded top speed never ran far past the GPS")
        XCTAssertTrue(drive.stats.marks.isEmpty, "no launch or stop was timed on a guessed forward")
        XCTAssertTrue(engine.reading.atRest, "stopped at the end")
    }
}
