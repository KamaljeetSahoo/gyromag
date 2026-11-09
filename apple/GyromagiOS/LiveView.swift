import GyromagKit
import SwiftUI

/// The meter. Default: the dot leans the way the car pulls, the speed sits under it, and one
/// button keeps a drive. Advanced: the ring gains the compass rose and the trace, and four
/// tiles of the person's own sit under it. Upright, the ring is above; on its side, the ring
/// is on the left and the rest on the right.
struct LiveView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    private var units = Units()
    private var prefs = Prefs()

    private var wide: Bool { verticalSizeClass == .compact }

    var body: some View {
        let r = app.reading
        Group {
            if wide {
                HStack(spacing: 24) {
                    VStack(spacing: 0) {
                        coach
                        ring
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        gLine
                    }
                    VStack(spacing: 12) {
                        flipSlot
                        Spacer(minLength: 0)
                        if prefs.advanced {
                            TileGrid()
                                .frame(maxHeight: 220)
                        } else {
                            speed
                            status
                                .frame(minHeight: 32)
                        }
                        buttons
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            } else {
                VStack(spacing: 0) {
                    coach
                        .padding(.top, 4)
                    Spacer(minLength: 8)
                    ring
                        .frame(maxWidth: prefs.advanced ? 260 : 340, maxHeight: prefs.advanced ? 260 : 340)
                        .padding(.horizontal, 28)
                    gLine
                        .padding(.top, 8)
                    flipSlot
                        .padding(.top, 6)
                    Spacer(minLength: 8)
                    if prefs.advanced {
                        TileGrid()
                            .frame(height: 196)
                            .padding(.horizontal, 20)
                        status
                            .frame(minHeight: 36)
                            .padding(.horizontal, 20)
                    } else {
                        speed
                        status
                            .frame(minHeight: 44)
                            .padding(.top, 2)
                            .padding(.horizontal, 20)
                    }
                    Spacer(minLength: 4)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Ink.background)
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaBar(edge: .top) { header }
        .safeAreaBar(edge: .bottom) {
            if !wide {
                BottomBar { buttons }
            }
        }
        .sensoryFeedback(Feel.started, trigger: app.driveStarts)
        .sensoryFeedback(Feel.success, trigger: app.driveStops)
        .sensoryFeedback(Feel.choice, trigger: app.flips)
        .sensoryFeedback(Feel.level, trigger: app.levelTaps)
        .animation(.smooth(duration: 0.3), value: prefs.advanced)
    }

    private var header: some View {
        HStack {
            GlassIconButton(symbol: "clock.arrow.circlepath", label: Words.drives) { app.showingDrives = true }
            Spacer()
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    GlassIconButton(symbol: "questionmark", label: Words.howTo) { app.showingIntro = true }
                    GlassIconButton(symbol: "gearshape", label: Words.settings) { app.showingSettings = true }
                }
            }
        }
        .padding(.horizontal, 20)
    }

    private var coach: some View {
        ZStack {
            if let coach = app.coach {
                CoachBubble(symbol: coach.symbol, text: coach.text)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .frame(minHeight: 48)
        .animation(.smooth(duration: 0.3), value: app.coach)
    }

    private var ring: some View {
        let r = app.reading
        return GBall(g: r.g, peak: r.peak, trail: app.trail, found: r.forward == .found,
                     advanced: prefs.advanced, trace: app.trace, heading: r.heading == nil ? nil : app.headingShown,
                     roll: r.roll, level: prefs.level)
            .overlay(alignment: .bottomTrailing) {
                if app.isDemo, !Demo.quiet {
                    Text(Words.demo)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Ink.tertiary)
                        .padding(.trailing, 4)
                }
            }
    }

    /// A slot of fixed height between the ring and the rest, where Flip forward fades in while
    /// forward is still a guess. Empty, it keeps its space, so nothing below ever moves.
    private var flipSlot: some View {
        let r = app.reading
        let wanted = r.forward == .guess && !r.mountMoving
        return ZStack {
            if wanted {
                GlassPill(title: Words.flip, symbol: "arrow.up.arrow.down") { app.flipForward() }
                    .transition(.opacity)
            }
        }
        .frame(height: 48)
        .animation(.smooth(duration: 0.3), value: wanted)
    }

    private var gLine: some View {
        Text(Formatting.g(app.reading.g.horizontal))
            .font(.callout.monospacedDigit())
            .foregroundStyle(Ink.secondary)
            .contentTransition(.numericText())
            .animation(.linear(duration: 0.1), value: app.reading.g.horizontal)
            .accessibilityHidden(true)
    }

    /// The one thing to press. Nothing else ever sits with it, so it never moves.
    private var buttons: some View {
        let r = app.reading
        return PrimaryButton(title: r.recording ? Words.stop : Words.startDrive) {
            if r.recording { app.stopDrive() } else { app.startDrive() }
        }
        .animation(.smooth(duration: 0.25), value: r.recording)
    }

    /// The speed, big. Dimmed while no fix stands behind it; a dash when none ever has.
    private var speed: some View {
        let r = app.reading
        let known = r.speedKnown
        let missing = app.locationDenied && !known
        let value = missing ? "--" : Formatting.speed(r.speed, units.unit)
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(value)
                .font(.system(size: typeSize.isAccessibilitySize || wide ? 56 : 76, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(missing ? Ink.tertiary : known ? Ink.primary : Ink.secondary)
            Text(units.unit.label)
                .font(.title3.weight(.medium))
                .foregroundStyle(Ink.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Speed"))
        .accessibilityValue(Text(known ? "\(value) \(units.unit.label)" : Words.speedIsGuess))
        .accessibilityAddTraits(.updatesFrequently)
    }

    /// Under the speed or the tiles, one line at most: the figure that just landed, the drive's
    /// clock, or that the speed is a guess; and the clock when asked for. Speed refused: the
    /// way to allow it.
    @ViewBuilder private var status: some View {
        let r = app.reading
        VStack(spacing: 4) {
            if app.locationDenied {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                } label: {
                    Banner(title: Words.speedNeedsLocation, note: Words.allowInSettings) {
                        LocationOffPictogram()
                    }
                }
                .buttonStyle(PressableStyle())
                .padding(.top, 8)
            } else if let landed = app.landed {
                Text(landed)
                    .font(.callout.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Ink.primary)
                    .transition(.opacity.combined(with: .offset(y: 8)))
                    .id(landed)
            } else if let elapsed = r.elapsed {
                Text(Formatting.clock(elapsed))
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(Ink.secondary)
                    .contentTransition(.numericText())
                    .accessibilityLabel(Text("Drive time"))
                    .accessibilityValue(Text(Formatting.duration(elapsed)))
            } else if !r.speedKnown, r.live, r.speed > 0.5 {
                Text(Words.speedIsGuess)
                    .font(.footnote)
                    .foregroundStyle(Ink.secondary)
            }
            if prefs.clock, !prefs.advanced {
                ClockLine()
            }
        }
    }
}
