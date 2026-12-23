# Lean

[![Tests](https://github.com/KamaljeetSahoo/gyromag/actions/workflows/tests.yml/badge.svg)](https://github.com/KamaljeetSahoo/gyromag/actions/workflows/tests.yml)

A g-force meter for an iPhone on a car mount. The dot leans the way the car pulls, the speed sits
under it, and one button keeps a drive with its 0–100, quarter mile and braking figures. It works
offline, and nothing leaves the phone.

<p>
  <img src="store/screenshots/1-meter.png" width="200" alt="The meter mid-launch">
  <img src="store/screenshots/2-advanced.png" width="200" alt="The Advanced view in a bend">
  <img src="store/screenshots/3-result.png" width="200" alt="A drive's result">
</p>

## What it does

- **The meter.** A ring with a dot that leans with the car's pull, and the speed under it.
  Forward is found on its own while you drive; Flip forward is one tap if it is wrong.
- **Figures.** 0–50 and 0–100 km/h (0–30 and 0–60 mph), ⅛ and ¼ mile with the trap speed, and
  100–0 km/h (60–0 mph) stopping distance.
- **Drives.** Each keeps its trace and route, drawn in grey with no map tiles, and can be shared
  as CSV. Drives are files you can see in Files › On My iPhone › Lean › Drives.
- **Two views.** Default is the ring, the dot and the speed. Advanced adds a compass rose and the
  trace, and four tiles you choose by tapping them. Both work upright and on their side.
- **A level.** A faint line through the ring stays level with the world and taps once when the
  phone sits square.

No account, no server, no analytics. See the [privacy policy](PRIVACY.md) and
[support](SUPPORT.md).

## Build

Needs Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
cp apple/Config/Local.xcconfig.example apple/Config/Local.xcconfig   # your Team ID, for a phone
xcodegen generate --spec apple/project.yml
open apple/Gyromag.xcodeproj
```

A fresh clone builds for the Simulator without a Team ID. The engine's tests run on a Mac:

```bash
swift test --package-path apple/Packages/GyromagKit
```

## Layout

```
apple/project.yml               XcodeGen spec for the app
apple/Packages/GyromagKit       the engine, no UI: the car frame, finding forward, fused speed,
                                launch and braking timing, the drive record and its store
apple/GyromagiOS                the app: the meter, a drive's result, drives, settings, intro
apple/Shared                    the look: greys, glass controls, drawn pictures, settings rows
apple/Icon/AppIcon.icon         the Liquid Glass icon
store/                          the App Store listing and screenshots
```

Lean was called Gyromag while it was built, and the code, the package and the bundle ID keep
that name.

## How it reads the car

- **Down** comes from Core Motion's gravity. **Forward** starts as the mount's guess (the back of
  an upright phone, the top of a flat one) and is learned from the acceleration reading while the
  GPS speed climbs or falls. A found forward lapses when the readings stop agreeing, as they do
  for a phone held in a hand: the engine assumes a phone fixed to the vehicle.
- **Speed** is GPS at one fix a second, carried between fixes by the accelerometer and pinned to
  zero at rest, so 0–100 reads to a tenth. While forward is still a guess, the speed follows the
  GPS alone, and a speed with no fix behind it is dimmed.
- **Figures** are interpolated between 50 Hz samples. A launch counts only from a true standstill,
  and only once forward is found: drive off, stop, then launch.

## Every screen on the Simulator

The Simulator has no sensors, so debug builds run a scripted drive, labelled Demo. Each screen
is reachable by a launch argument:

```
-GyromagDemo live|driving|result|drives|settings|intro|nolocation|nomotion
-GyromagView standard|advanced     -GyromagTiles speed,acceleration,gForce,clock
-GyromagClock YES|NO               -GyromagLevel YES|NO
-GyromagUnits device|kilometres|miles
-GyromagHaptics on|off             -GyromagIntroSeen NO
-GyromagDemoQuiet YES              hides the Demo caption, for screenshots
```

On a phone, `-GyromagDemoFeed YES` runs the same drive in place of the sensors.

Releasing is in [docs/releasing.md](docs/releasing.md).

## License

[MIT](LICENSE)
