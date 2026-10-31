import GyromagKit
import SwiftUI

/// The meter. The dot leans the way the car pulls, the speed sits under it, and one button keeps
/// a drive. Drives, how it works and Settings are small glass buttons at the top.
struct LiveView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    private var units = Units()
    private var look = Look()

    var body: some View {
        let r = app.reading
        VStack(spacing: 0) {
            ZStack {
                if let coach = app.coach {
                    CoachBubble(symbol: coach.symbol, text: coach.text)
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
            .frame(minHeight: 48)
            .animation(.smooth(duration: 0.3), value: app.coach)
            .padding(.top, 4)

            Spacer(minLength: 8)

            GBall(g: r.g, peak: r.peak, trail: app.trail, found: r.forward == .found,
                  look: look.look, trace: app.trace, heading: r.heading == nil ? nil : app.headingShown, route: r.route)
                .frame(maxWidth: 340, maxHeight: 340)
                .padding(.horizontal, 28)
                .overlay(alignment: .bottomTrailing) {
                    if app.isDemo {
                        Text(Words.demo)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Ink.tertiary)
                            .padding(.trailing, 4)
                    }
                }

            Text(Formatting.g(r.g.horizontal))
                .font(.callout.monospacedDigit())
                .foregroundStyle(Ink.secondary)
                .contentTransition(.numericText())
                .animation(.linear(duration: 0.1), value: r.g.horizontal)
                .padding(.top, 10)
                .accessibilityHidden(true)

            Spacer(minLength: 8)

            speed
            status
                .frame(minHeight: 44)
                .padding(.top, 2)
                .padding(.horizontal, 20)

            Spacer(minLength: 4)
        }
        .frame(maxWidth: .infinity)
        .background(Ink.background)
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaBar(edge: .top) { header }
        .safeAreaBar(edge: .bottom) {
            BottomBar {
                PrimaryButton(title: r.recording ? Words.stop : Words.startDrive) {
                    if r.recording { app.stopDrive() } else { app.startDrive() }
                }
                .animation(.smooth(duration: 0.25), value: r.recording)
                if r.forward == .guess, !r.mountMoving {
                    QuietButton(title: Words.flip) { app.flipForward() }
                        .transition(.opacity)
                }
            }
            .animation(.smooth(duration: 0.3), value: r.forward)
        }
        .sensoryFeedback(Feel.started, trigger: app.driveStarts)
        .sensoryFeedback(Feel.success, trigger: app.driveStops)
        .sensoryFeedback(Feel.choice, trigger: app.flips)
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

    /// The speed, big. Dimmed while no fix stands behind it; a dash when none ever has.
    private var speed: some View {
        let r = app.reading
        let known = r.speedKnown
        // Refused and never known: Weather's "--", not a number that was never measured.
        let missing = app.locationDenied && !known
        let value = missing ? "--" : Formatting.speed(r.speed, units.unit)
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(value)
                .font(.system(size: typeSize.isAccessibilitySize ? 56 : 76, weight: .semibold, design: .rounded))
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

    /// Under the speed, one line at most: the figure that just landed, the drive's clock, or
    /// that the speed is a guess. Speed refused: the way to allow it.
    @ViewBuilder private var status: some View {
        let r = app.reading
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
    }
}
