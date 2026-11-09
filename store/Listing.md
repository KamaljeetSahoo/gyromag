# App Store listing

Everything App Store Connect asks for, ready to paste. Replace NAME once the name is chosen (the
store name must be unique across the store; "NAME: G-Force Meter" is the usual way round a
one-word name that is taken, with the short word kept as the name on the phone).

## Name
NAME

## Subtitle (30 characters)
G-force meter for your car

## Category
Primary: Utilities. Secondary: Sports.

## Age rating
4+. No objectionable content. (The safe-use line is on the first screen.)

## Privacy policy URL
https://github.com/KamaljeetSahoo/gyromag/blob/master/PRIVACY.md
(Or the same file on GitHub Pages. The policy is in the repo as PRIVACY.md.)

## App privacy (the questionnaire)
Data not collected. Location and motion are read on the device and never leave it; there is no
server, no analytics, no advertising and no account.

## Export compliance
Uses no encryption beyond what iOS provides (ITSAppUsesNonExemptEncryption is false in the build).

## Keywords (100 characters)
g-force,gforce,g meter,0-100,0-60,launch,quarter mile,braking,car,speed,accelerometer,track day

## Promotional text (170 characters)
Put your iPhone on its car mount and watch the dot lean the way the car pulls. Speed, 0–100,
quarter mile and braking, all on the phone, nothing uploaded.

## Description
A g-force meter for your car.

Put your iPhone on its MagSafe mount, drive off, and watch the dot lean the way the car pulls.
NAME finds which way is forward on its own.

Start a drive and it keeps the figures: 0–50 and 0–100 km/h (0–30 and 0–60 mph), the eighth and
quarter mile with the speed through the trap, the 100–0 stopping distance, the hardest pull and
the hardest bend. Each drive keeps its trace and its route, drawn in grey. Share one as CSV.

Default view: the ring, the dot and your speed. Nothing else.

Advanced view, if you want it: a compass rose and your trace on the ring, and four tiles of your
choosing under it (speed, acceleration, g-force, a clock to the hundredth, heading, distance, the
route…). A spirit level sits behind the ring and taps once when the phone sits square.

Offline from end to end. No account, no server, no analytics. Your drives stay on your iPhone, in
a folder you can see in Files.

For closed roads and private land. Mind the law where you drive.

## What's new (1.0)
First release.

## Review notes
The app reads the phone's motion sensors and GPS. On the Simulator, and on a phone launched with
`-GyromagDemoFeed YES`, it runs a scripted drive labelled Demo, so every screen can be seen
without a car. Location is When In Use; the location background mode keeps a drive going while
the phone is locked on its mount. Nothing is sent anywhere.

## Screenshots
`store/screenshots/` holds six 6.9" shots (1320 × 2868) from the iPhone 17 Pro Max Simulator:
the meter mid-launch, the Advanced view in a bend, a result, the drives list, Settings, the intro.
