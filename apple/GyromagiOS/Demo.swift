import Foundation
import GyromagKit

/// Screens the Simulator can show without a car, for design review. Launch with `-GyromagDemo
/// <screen>`: live (the meter on the scripted drive), driving (a drive being kept), result (a
/// finished drive), drives (the list up), settings, intro, nolocation (speed refused), nomotion
/// (an iPhone without sensors). `-GyromagView standard|advanced`, `-GyromagClock YES|NO`,
/// `-GyromagLevel YES|NO`, `-GyromagTiles speed,acceleration,gForce,clock`, `-GyromagUnits
/// device|kilometres|miles` and `-GyromagHaptics on|off` stand in for the settings as kept;
/// `-GyromagIntroSeen NO` brings the intro back. On a
/// phone, `-GyromagDemoFeed YES` runs the scripted drive instead of the sensors. The Simulator
/// always runs the scripted drive, labelled Demo. Debug builds only.
enum Demo {
    static var screen: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "GyromagDemo")
        #else
        nil
        #endif
    }

    static var isActive: Bool { screen != nil }

    /// `-GyromagDemoQuiet YES` drops the Demo caption, for store screenshots.
    static var quiet: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "GyromagDemoQuiet")
        #else
        false
        #endif
    }

    static var wantsDemoFeed: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "GyromagDemoFeed")
        #else
        false
        #endif
    }

    /// A finished drive from the script, as if kept a while ago.
    static func drive(name: String? = nil, started: Date = Date().addingTimeInterval(-900)) -> Drive {
        let engine = DriveEngine()
        engine.start(at: 1000, date: started)
        let demo = DemoDrive()
        demo.run(through: engine, from: 1000)
        var drive = engine.stop(date: started.addingTimeInterval(demo.duration)) ?? Drive(name: "", started: started, ended: started, samples: [], stats: DriveStats())
        if let name { drive.name = name }
        return drive
    }

    /// Three drives for the list: today, yesterday, last week.
    static func drives() -> [Drive] {
        let now = Date()
        return [
            drive(started: now.addingTimeInterval(-900)),
            drive(name: "School run", started: now.addingTimeInterval(-86_400 - 3_600 * 3)),
            drive(name: "Coast road", started: now.addingTimeInterval(-86_400 * 6)),
        ]
    }

    @MainActor
    static func apply(to app: AppModel) {
        guard let screen else { return }
        switch screen {
        case "driving":
            app.startDrive()
        case "result":
            app.result = drive()
        case "drives":
            app.drives = drives()
            app.showingDrives = true
        case "settings":
            app.showingSettings = true
        case "intro":
            app.showingIntro = true
        case "nolocation":
            app.locationDenied = true
            app.demoWithoutFixes()
        case "nomotion":
            app.hasSensors = false
        default:
            break
        }
    }
}
