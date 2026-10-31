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

**Decisions.** Launch straight into the meter (Measure's shape), not a Home screen. The result's
three figures are on the main UI because they are the result, as a length is in Measure; the rest
is under Technical details. No haptic lands during a drive. Portrait only for now.
