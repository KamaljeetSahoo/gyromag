# Handoff

**2026-11-01. First build.** The whole flow runs on the Simulator from the scripted drive and the
engine is unit-tested (15 tests: the car frame from the mount's guess, forward learned and
flipped, the demo drive's figures within tolerance, launch only from a standstill, stopping
distance, the store and CSV, units and formatting, every line ≤ 7 words).

Checked by hand on the Simulator (iPhone 17 Pro, iOS 26): every `-GyromagDemo` screen at the
default size and four of them at the accessibility-large size. VoiceOver labels and Reduce Motion
are in the code (every ambient loop pauses on `accessibilityReduceMotion`; the meter is one
element with a spoken value) but were not run with VoiceOver on.

**Not yet done on a phone.** No real drive has been recorded. The first drive should check:

- the sign convention (`Convention.readingIsReaction`): if the dot leans *back* when the car
  pulls away before forward is learned, the constant is wrong; the finder corrects it within
  about two seconds of driving either way, and Flip forward is one tap;
- the mount: `DriveEngine.handSpin` (1.8 rad/s) separates a hand from a bend, and a loose arm's
  wobble is what the 0.15 s smoother is for;
- how 0–100 compares with a timing box; the fused speed should land within a quarter second.

**Same day, later: the meter's looks and the route.** Settings › Meter: Dot, Trace, Compass,
Route (`MeterLook`). Heading is the GPS course while moving, held while still, unwrapped in the
model so a turn through north never spins the rose the long way. The live route is the last ten
minutes of fixes, scaled to the last minute and a half. A drive keeps its route (`Drive.path`, one
point a fix; older files read back with none) and its result draws it. No map tiles anywhere, by
choice: offline, grey, and nothing to download.

**Walked end to end on the Simulator (2026-11-01, later).** First launch's intro, Start → Stop →
result, rename, share (the CSV carries the new name), Done, the drives list, a drive pushed from
it (the sheet grows to full height), delete with its confirmation back to the empty list, Settings
› Meter and Units applying live behind the sheet, the ? sheet, and leaving for the Home screen and
coming back (the feed resumes, settings hold). Three things found and fixed on the way: the road
pictogram's dot sat outside its tile, the share sheet kept the old name after a rename, and the
drives sheet stayed half-height with a drive open. Installed and running on the owner's iPhone
16 Pro Max; a real drive is still to come.

**Two views, landscape, the level, tiles (2026-11-01, night).** The looks became features: Default
is the ring, dot and speed; Advanced adds the rose and trace to the ring and four tiles under it
(`Tile`, four slots kept as names joined by commas; a tap on a tile is a menu). Landscape puts the
ring left and the rest right (`verticalSizeClass == .compact`); the compass follows the device
orientation (`CLLocationManager.headingOrientation`). The level is `Reading.roll` from gravity: a
faint line through the ring turned by −roll, brighter within 0.7° of square, one light tap as it
arrives (hysteresis 2.5°). Technical details are gone from the UI; Advanced results show every
figure; Settings ends with a quiet version line. Checked on the Simulator in both views, both
orientations; the level's line and tap were checked by code only, since the Simulator never tilts.

**First readings from the road (2026-11-01, early morning).** Four drives pulled off the phone
with `devicectl device copy from … --domain-type appDataContainer --source Documents/Drives`. GPS,
route and saving were sound (one fix a second, no gaps, mean accuracy about 1 m/s). The g readings
and the fused speed were not: forward was never confirmed and the speed ran to 79 km/h where the
GPS saw 57. The rides were made on a motorcycle with a pillion holding the phone in a hand, which
the engine cannot read: replaying the learner over the saved samples showed the pull's direction
in the phone's frame swinging through 60°, 150° and 180° between ten-second windows. Three changes
followed. The learner sees a smoothed reading (`DriveEngine.learnTime`), needs 0.3 g·s to confirm
and lapses below a coherence of 0.5, so a hand-held phone stays, and returns to, "Forward is a
guess". While forward is a guess the fuser rides the GPS (`SpeedFuser.advance(trusted:)`: each fix
taken as it is, half the GPS trend between fixes) and the launch and braking timers are held, so
the first launch of a drive is learned from, not timed; the demo script gained a gentle drive-off
and stop before its launch for the same reason. Twenty kit tests pass, two of them new (the fuser
riding the GPS under a bogus pull; a hand-held stream keeping speed within 2 m/s of the GPS and
timing nothing). A drive on a real mount is still the test that matters.

**Towards the store (2026-11-10).** A drive is kept while it runs (`AppModel.keep`, every five
seconds, the recorder's one `id` so Stop writes the same file): proven on the Simulator by killing
the app ten seconds into the demo drive and finding the file, 101 samples, listed on relaunch. The
intro ends with "Closed roads only. Mind the law." The name people see is `Words.appName` and
`CFBundleDisplayName` in project.yml, two lines to change. The location string says what the
data is for and why it goes on with the phone locked; `PrivacyInfo.xcprivacy` declares no
tracking, no collected data, and the UserDefaults and system-uptime reasons; export compliance is
declared in the build. `PRIVACY.md` is the policy, `store/Listing.md` the listing text, and
`store/screenshots/` six 6.9" shots from the iPhone 17 Pro Max Simulator with `-GyromagDemoQuiet
YES` hiding the Demo caption. Large type (Accessibility L) checked on every screen; the figures
shrink to 0.45 so the clock tile fits. VoiceOver was checked by code only: pictograms hidden,
the ring an element with label and value, tiles labelled. Still not done: a drive on a real
mount, and the App Store Connect record itself, which needs the owner's account and the name.

**The tile menu on a real phone (2026-11-11).** On the owner's iPhone 16 Pro Max (iOS 26.7.2)
a pick in a tile's menu did nothing, while the same build on the iOS 26.4 Simulator took it.
Swapping the `Picker` for toggles did not help. The cause, reproduced on the iOS 27 Simulator
(iPhone 18 Pro, Xcode 27.2): the live readings redraw the grid many times a second, and an open
`Menu` rebuilt under the finger drops the pick, while the menus in Settings, which sit on nothing
live, work. Now each tile is its live face with a `TileMenu` laid over it: a clear button and
plain `Button` items, made `Equatable` on the current choice alone and drawn with `.equatable()`,
so the open menu is never rebuilt. Picks on two tiles landed and were kept. Debug builds print
`[tiles]` lines for each pick, readable from a phone with `devicectl device process launch
--console`.

**The name (2026-12-23).** Gyromag became Pull, then Lean: the App Store had two apps called
PULL and a driving g-force app called "Pull: Acceleration Tracker". "Lean" alone was free on five
stores; the listing uses "Lean: G-Force Meter" to stand apart from two tilt meters that start
with the word. Code, package, bundle id and launch arguments keep the Gyromag name.

**Decisions.** Launch straight into the meter (Measure's shape), not a Home screen. The result's
three figures are on the main UI because they are the result, as a length is in Measure; the rest
is under Technical details. No haptic lands during a drive. Portrait only for now.
