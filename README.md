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
  point. Until then the dot is hollow and the screen says so; Flip forward is one tap.
- **Speed** is GPS at one fix a second, carried between fixes by the accelerometer and pinned to
  zero at rest, so 0–100 reads to a tenth. A speed with no fix behind it is dimmed and called a
  guess.
- **Figures**: 0–50 and 0–100 km/h, 0–30 and 0–60 mph, ⅛ and ¼ mile with the trap speed, and
  100–0 km/h or 60–0 mph stopping distance, all interpolated between 50 Hz samples. A launch only
  counts from a true standstill.

## The meter's looks

Settings › Meter picks how the ring is drawn, all on the phone, nothing downloaded:

- **Dot**: the dot alone.
- **Trace**: the drive's readings gather under the dot, the way the result draws them.
- **Compass**: a rose around the ring turns with the car, from the GPS course.
- **Route**: the road just driven runs under the ring, heading-up, the car at the centre.

A drive's result draws its route too, north-up, from where it began to where it ended.

## Seeing every screen on the Simulator

The Simulator has no sensors, so it runs a scripted drive, labelled Demo. Each screen is reachable
by a launch argument: `-GyromagDemo live|driving|result|drives|settings|intro|nolocation|nomotion`,
with `-GyromagLook dot|trace|compass|route`, `-GyromagUnits device|kilometres|miles`,
`-GyromagHaptics on|off`, `-GyromagIntroSeen NO`.
