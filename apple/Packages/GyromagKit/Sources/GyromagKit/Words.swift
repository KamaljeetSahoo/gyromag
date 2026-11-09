import Foundation

/// Every line the screens say, in the person's words, seven words or fewer (a test counts).
public enum Words {
    /// The name people see. Changing it here and in project.yml renames the app.
    public static let appName = "Gyromag"

    // Coaching, over the meter.
    public static let onMount = "Put it on the mount"
    public static let driveOff = "Drive off. Forward is found."
    public static let findingForward = "Finding forward"
    public static let forwardFound = "Forward found"
    public static let keepOnMount = "Keep it on the mount"
    public static let lookingForGPS = "Looking for GPS"
    public static let speedNeedsLocation = "Speed needs Location"
    public static let allowInSettings = "Allow it in Settings"
    public static let speedIsGuess = "Speed is a guess"
    public static let forwardIsGuess = "Forward is a guess"

    // Buttons.
    public static let startDrive = "Start drive"
    public static let stop = "Stop"
    public static let flip = "Flip forward"
    public static let done = "Done"
    public static let start = "Start"
    public static let gotIt = "Got it"
    public static let delete = "Delete"
    public static let rename = "Rename"
    public static let share = "Share"

    // Intro.
    public static let howTo = "How it works"
    public static let introNote = "Three things. \(appName) does the rest."
    public static let introSafety = "Closed roads only. Mind the law."
    public static let introMount = "Put it on the mount"
    public static let introMountNote = "Screen to you, back to the road."
    public static let introDrive = "Drive off"
    public static let introDriveNote = "Forward is found on its own."
    public static let introWatch = "Watch the dot"
    public static let introWatchNote = "It leans the way the car pulls."

    // Drives.
    public static let drives = "Drives"
    public static let noDrives = "No drives yet"
    public static let noDrivesNote = "Tap Start drive to keep one."
    public static let staysOnPhone = "Stays on your iPhone."

    // Result.
    public static let topSpeed = "Top speed"
    public static let braking = "Braking"
    public static let notReached = "Not reached"
    public static let forwardUnsure = "Forward was never confirmed"
    public static let forwardUnsureNote = "Left and right may be swapped."
    public static let speedUnsure = "Speed was a guess at times"
    public static let speedUnsureNote = "GPS came and went."
    public static let deleteDrive = "Delete this drive?"
    public static let deleteNote = "Its trace goes too."

    // Settings.
    public static let settings = "Settings"
    public static let units = "Units"
    public static let haptics = "Haptics"
    public static let hapticsWhat = "A tap as drives start and stop."
    public static let view = "View"
    public static let viewWhat = "Compass, trace and tiles of your own."
    public static let clock = "Clock"
    public static let clockWhat = "The time, to the hundredth."
    public static let level = "Level"
    public static let levelWhat = "A tap when the phone sits square."
    public static let route = "Route"
    public static let empty = "Empty"
    public static let headingUnknown = "Drive to find north"
    public static func deviceUses(_ unit: SpeedUnit) -> String { "Your iPhone uses \(unit.label)." }

    // Failure.
    public static let noSensors = "No motion sensors here"
    public static let noSensorsNote = "Gyromag needs an iPhone to read g."
    public static let demo = "Demo"

    /// For the test that counts words.
    public static let all: [String] = [
        onMount, driveOff, findingForward, forwardFound, keepOnMount, lookingForGPS, speedNeedsLocation,
        allowInSettings, speedIsGuess, forwardIsGuess, startDrive, stop, flip, done, start, gotIt, delete,
        rename, share, howTo, introNote, introMount, introMountNote, introDrive, introDriveNote, introWatch,
        introWatchNote, introSafety, drives, noDrives, noDrivesNote, staysOnPhone, topSpeed, braking, notReached,
        forwardUnsure, forwardUnsureNote, speedUnsure, speedUnsureNote, deleteDrive, deleteNote, settings,
        units, haptics, hapticsWhat, deviceUses(.kilometresPerHour), noSensors, noSensorsNote, demo,
        view, viewWhat, clock, clockWhat, level, levelWhat, route, empty, headingUnknown,
    ] + ViewChoice.allCases.map(\.title) + Tile.allCases.map(\.title)
}
