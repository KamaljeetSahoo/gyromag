import GyromagKit
import SwiftUI

/// A drive, finished: its whole trace, its name, the three figures people ask for, any caveat,
/// and the rest under Technical details.
struct ResultView: View {
    let drive: Drive
    /// Pushed from the list, with the system's back button; else presented, with a ✕.
    var inList = false
    let onClose: () -> Void

    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    private var units = Units()
    @State private var renaming = false
    @State private var newName = ""
    @State private var deleting = false
    @State private var csv: URL?

    /// The copy the app holds, so a rename shows at once.
    private var current: Drive { app.drives.first { $0.id == drive.id } ?? drive }

    var body: some View {
        let drive = current
        let stats = drive.stats
        ScrollViewReader { scroller in
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    GTrace(samples: drive.samples, peak: stats.peakPoint)
                        .frame(maxWidth: .infinity)
                        .frame(height: 300)
                        .padding(18)
                        .card()
                        .riseIn()

                    VStack(alignment: .leading, spacing: 4) {
                        Button {
                            newName = drive.name
                            renaming = true
                        } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(drive.name)
                                    .font(.driveName)
                                    .multilineTextAlignment(.leading)
                                Image(systemName: "pencil")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Ink.tertiary)
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(drive.name))
                        .accessibilityHint(Text("Renames the drive"))
                        Text("\(Formatting.when(drive.started)) · \(Formatting.duration(stats.duration))")
                            .font(.subheadline)
                            .foregroundStyle(Ink.secondary)
                    }
                    .riseIn(delay: 0.05)

                    figures(stats)
                        .riseIn(delay: 0.08)

                    if drive.path.count >= 2 {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(Words.route)
                            RouteDrawing(path: drive.path, lineWidth: 2.5)
                                .frame(maxWidth: .infinity)
                                .frame(height: 240)
                                .padding(18)
                                .card()
                        }
                        .riseIn(delay: 0.1)
                    }

                    if !stats.forwardConfirmed {
                        Banner(title: Words.forwardUnsure, note: Words.forwardUnsureNote) { TwoWaysPictogram() }
                            .riseIn(delay: 0.12)
                    }
                    if !stats.speedReliable {
                        Banner(title: Words.speedUnsure, note: Words.speedUnsureNote) { LocationOffPictogram() }
                            .riseIn(delay: 0.14)
                    }

                    TechnicalDetails(cells: details(drive), scroller: scroller)
                        .riseIn(delay: 0.16)
                }
                .padding(.horizontal, 20)
                .padding(.top, inList ? 8 : 8)
                .padding(.bottom, 8)
            }
            .scrollIndicators(.hidden)
        }
        .background(Ink.background)
        .toolbar(inList ? .visible : .hidden, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .top) {
            if !inList { CloseBar(action: onClose) }
        }
        .safeAreaBar(edge: .bottom) {
            BottomBar {
                HStack(spacing: 10) {
                    PrimaryButton(title: Words.done, action: onClose)
                    if let csv {
                        ShareLink(item: csv) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(Ink.primary)
                                .frame(width: 56, height: 56)
                                .contentShape(.rect(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 18))
                        .accessibilityLabel(Text(Words.share))
                    }
                    Button {
                        deleting = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Ink.primary)
                            .frame(width: 56, height: 56)
                            .contentShape(.rect(cornerRadius: 18))
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 18))
                    .accessibilityLabel(Text(Words.delete))
                }
            }
        }
        .alert(Words.rename, isPresented: $renaming) {
            TextField("Name", text: $newName)
            Button("Save") { app.rename(drive, to: newName) }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog(Text(Words.deleteDrive), isPresented: $deleting, titleVisibility: .visible) {
            Button(Words.delete, role: .destructive) {
                app.delete(drive)
                onClose()
            }
        } message: {
            Text(Words.deleteNote)
        }
        .sensoryFeedback(Feel.aside, trigger: app.deletions)
        // Written again after a rename, so the share sheet carries the new name.
        .task(id: drive.name) { csv = app.csvFile(for: drive) }
    }

    /// Top speed, the launch everyone quotes, the hardest stop.
    private func figures(_ stats: DriveStats) -> some View {
        let unit = units.unit
        let launch = stats.mark(.launchToSpeed, target: unit.launchTarget)
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            Figure(value: Formatting.speed(stats.topSpeed, unit), unit: unit.label, title: Words.topSpeed)
            Figure(value: launch.map { String(format: "%.1f", $0.seconds) } ?? "—", unit: launch == nil ? nil : "s", title: unit.launchTitle)
            Figure(value: String(format: "%.2f", stats.peakBraking), unit: "g", title: Words.braking)
        }
    }

    private func details(_ drive: Drive) -> [(key: String, value: String)] {
        let s = drive.stats
        let unit = units.unit
        var cells: [(key: String, value: String)] = [
            ("Duration", Formatting.duration(s.duration)),
            ("Distance", Formatting.distance(s.distance, unit)),
            ("Hardest pull", Formatting.g(s.peakAcceleration)),
            ("Hardest bend", Formatting.g(s.peakLateral)),
            ("Hardest stop", Formatting.g(s.peakBraking)),
        ]
        func time(_ target: Double, _ title: String) {
            if let m = s.mark(.launchToSpeed, target: target) { cells.append((title, Formatting.seconds(m.seconds))) }
        }
        time(Targets.kmh50, "0–50 km/h")
        time(Targets.kmh100, "0–100 km/h")
        time(Targets.mph30, "0–30 mph")
        time(Targets.mph60, "0–60 mph")
        if let m = s.mark(.launchToDistance, target: Targets.eighthMile) {
            cells.append(("⅛ mile", "\(Formatting.seconds(m.seconds)) at \(Formatting.speed(m.trapSpeed, unit)) \(unit.label)"))
        }
        if let m = s.mark(.launchToDistance, target: Targets.quarterMile) {
            cells.append(("¼ mile", "\(Formatting.seconds(m.seconds)) at \(Formatting.speed(m.trapSpeed, unit)) \(unit.label)"))
        }
        if let m = s.mark(.brakeToStop, target: Targets.kmh100) { cells.append(("100–0 km/h", Formatting.shortDistance(m.metres, unit))) }
        if let m = s.mark(.brakeToStop, target: Targets.mph60) { cells.append(("60–0 mph", Formatting.shortDistance(m.metres, unit))) }
        cells.append(("GPS behind speed", "\(Int((s.speedKnownShare * 100).rounded()))%"))
        cells.append(("GPS speed accuracy", s.meanSpeedAccuracy.map { String(format: "±%.1f m/s", $0) } ?? "—"))
        cells.append(("Forward", s.forwardConfirmed ? "Learned from driving" : "The mount's guess"))
        cells.append(("Trace", "\(drive.samples.count) points, 10 a second"))
        cells.append(("File", "\(drive.id.uuidString).json"))
        return cells
    }
}

/// One figure on a result: the value big, its unit small, what it is beneath.
struct Figure: View {
    let value: String
    var unit: String?
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(.title, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                if let unit {
                    Text(unit)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Ink.secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            Text(title)
                .font(.footnote)
                .foregroundStyle(Ink.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .card(radius: 16)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(value == "—" ? Words.notReached : "\(value) \(unit ?? "")"))
    }
}
