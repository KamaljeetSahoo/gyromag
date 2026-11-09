# Gyromag

A g-force meter for an iPhone on a car's MagSafe mount. Open it and the dot leans the way the
car pulls; the speed sits under it; one button keeps a drive. Nothing is uploaded: drives are
JSON files in the app's Documents folder (On My iPhone › Gyromag › Drives), and a drive can be
shared as CSV.

```
apple/project.yml                 XcodeGen spec (generates apple/Gyromag.xcodeproj, never committed)
apple/Packages/GyromagKit         the engine, no UI: car frame, finding forward, fused speed,
                                  launch and braking timing, the drive record, its store
apple/GyromagiOS                  the app: the meter, a drive's result, drives, settings, intro
apple/Shared                      the look: greys, glass controls, drawn pictures, settings rows
apple/Icon/AppIcon.icon           the Liquid Glass icon
```

## Build

```bash
brew install xcodegen
cp apple/Config/Local.xcconfig.example apple/Config/Local.xcconfig   # your Team ID, for a phone
xcodegen generate --spec apple/project.yml
open apple/Gyromag.xcodeproj
```

The engine's tests run on a Mac without a phone:

```bash
swift test --package-path apple/Packages/GyromagKit
```

## How it reads the car

- **Down** comes from Core Motion's gravity. **Forward** starts as the mount's guess (the back of
  an upright phone, or the top of a flat one) and is learned from the acceleration reading while
  the GPS speed climbs or falls, so every sign comes out right whichever way Core Motion's numbers
  point. Until then the dot is hollow and the screen says so; Flip forward is one tap. A found
  forward lapses when the readings stop agreeing, as they do for a phone held in a hand: the
  engine assumes a phone fixed to the vehicle and says so when that is not what it sees.
- **Speed** is GPS at one fix a second, carried between fixes by the accelerometer and pinned to
  zero at rest, so 0–100 reads to a tenth. While forward is still a guess the accelerometer is not
  read as speed at all: the speed rides the GPS, run on between fixes along the GPS's own trend. A
  speed with no fix behind it is dimmed and called a guess.
- **Figures**: 0–50 and 0–100 km/h, 0–30 and 0–60 mph, ⅛ and ¼ mile with the trap speed, and
  100–0 km/h or 60–0 mph stopping distance, all interpolated between 50 Hz samples. A launch only
  counts from a true standstill, and only once forward is found: drive off, stop, then launch.

## Two views

Settings › View. The app opens in whichever was chosen last.

- **Default**: the ring, the dot and the speed. Nothing else, unless the Clock is switched on.
- **Advanced**: the ring gains the compass rose and the drive's trace, and four tiles sit under
  it. Tap a tile to pick what it shows: Speed, Acceleration, G-force, Clock, Peak g, Heading,
  Drive time, Distance, Last figure, Route, or Empty. Four slots, so the screen always lays out
  the same. A drive's result shows every figure it made.

Either way up: upright, the ring is above; on its side, the ring is on the left and the rest on
the right. A faint line through the ring stays level with the world and brightens when the phone
sits square, with one light tap at 0°, 90°, 180° and 270° (Settings › Level).

## Seeing every screen on the Simulator

The Simulator has no sensors, so it runs a scripted drive, labelled Demo. Each screen is reachable
by a launch argument: `-GyromagDemo live|driving|result|drives|settings|intro|nolocation|nomotion`,
with `-GyromagView standard|advanced`, `-GyromagClock YES|NO`, `-GyromagLevel YES|NO`,
`-GyromagTiles speed,acceleration,gForce,clock`, `-GyromagUnits device|kilometres|miles`,
`-GyromagHaptics on|off`, `-GyromagIntroSeen NO`.

## Release

Everything the store asks for lives in the repo: `PRIVACY.md` (the policy, link to it from the
listing), `store/Listing.md` (name, subtitle, description, keywords, review notes) and
`store/screenshots/` (six 6.9" shots from the iPhone 17 Pro Max Simulator). Nothing is tracked
or collected, and `apple/GyromagiOS/PrivacyInfo.xcprivacy` says so.

To rename the app, change `Words.appName` and `CFBundleDisplayName` in `apple/project.yml`, then
regenerate. The store name must be unique across the store; the usual way round a taken word is
"Name: G-Force Meter" in the listing with the short word kept on the phone.

An archive for the store:

    xcodebuild -project apple/Gyromag.xcodeproj -scheme GyromagiOS -configuration Release \
      -destination 'generic/platform=iOS' -archivePath apple/build/Gyromag.xcarchive \
      -allowProvisioningUpdates archive

Then Xcode › Window › Organizer › Distribute App, once the app record exists in App Store Connect.
