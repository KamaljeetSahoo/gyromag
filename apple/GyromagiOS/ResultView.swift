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
    private var prefs = Prefs()
    @State private var renaming = false
    @State private var newName = ""
    @State private var deleting = false
    @State private var csv: URL?

    /// The copy the app holds, so a rename shows at once.
    private var current: Drive { app.drives.first { $0.id == drive.id } ?? drive }

    var body: some View {
        let drive = current
        let stats = drive.stats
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
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 8)
        }
        .scrollIndicators(.hidden)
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

    /// Top speed, the launch everyone quotes, the hardest stop. Advanced: every figure the drive
    /// made, three to a row.
    @ViewBuilder private func figures(_ stats: DriveStats) -> some View {
        let unit = units.unit
        let launch = stats.mark(.launchToSpeed, target: unit.launchTarget)
        let columns = typeSize.isAccessibilitySize ? 1 : 3
        let grid = Array(repeating: GridItem(.flexible(), spacing: 10), count: columns)
        LazyVGrid(columns: grid, spacing: 10) {
            Figure(value: Formatting.speed(stats.topSpeed, unit), unit: unit.label, title: Words.topSpeed)
            Figure(value: launch.map { String(format: "%.1f", $0.seconds) } ?? "—", unit: launch == nil ? nil : "s", title: unit.launchTitle)
            Figure(value: String(format: "%.2f", stats.peakBraking), unit: "g", title: Words.braking)
            if prefs.advanced {
                ForEach(Self.more(stats, unit), id: \.title) { f in
                    Figure(value: f.value, unit: f.unit, title: f.title)
                }
            }
        }
    }

    private struct More: Hashable {
        let value: String
        let unit: String?
        let title: String
    }

    /// The rest, for Advanced: the shorter launch, the mile fractions, the stop, the hardest
    /// pulls, how far and how long.
    private static func more(_ s: DriveStats, _ unit: SpeedUnit) -> [More] {
        var list: [More] = []
        if let m = s.mark(.launchToSpeed, target: unit.shortLaunchTarget) {
            list.append(More(value: String(format: "%.1f", m.seconds), unit: "s", title: unit.shortLaunchTitle))
        }
        if let m = s.mark(.launchToDistance, target: Targets.eighthMile) {
            list.append(More(value: String(format: "%.1f", m.seconds), unit: "s", title: "⅛ mile"))
        }
        if let m = s.mark(.launchToDistance, target: Targets.quarterMile) {
            list.append(More(value: String(format: "%.1f", m.seconds), unit: "s", title: "¼ mile"))
            list.append(More(value: Formatting.speed(m.trapSpeed, unit), unit: unit.label, title: "¼ mile trap"))
        }
        let brake = unit == .kilometresPerHour ? Targets.kmh100 : Targets.mph60
        if let m = s.mark(.brakeToStop, target: brake) {
            list.append(More(value: Formatting.shortDistance(m.metres, unit), unit: nil, title: unit.brakeTitle))
        }
        list.append(More(value: String(format: "%.2f", s.peakAcceleration), unit: "g", title: "Hardest pull"))
        list.append(More(value: String(format: "%.2f", s.peakLateral), unit: "g", title: "Hardest bend"))
        list.append(More(value: Formatting.distance(s.distance, unit), unit: nil, title: "Distance"))
        list.append(More(value: Formatting.duration(s.duration), unit: nil, title: "Duration"))
        return list
    }
}

/// One figure on a result: the value big, its unit small, what it is beneath.
struct Figure: View {
    let value: String
    var unit: String?
    let title: String
    /// Quieter: a guess, or nothing yet.
    var dim = false
    /// No card of its own: a tile draws it.
    var bare = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(.title, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(dim ? Ink.secondary : Ink.primary)
                if let unit {
                    Text(unit)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Ink.secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.45)
            Text(title)
                .font(.footnote)
                .foregroundStyle(Ink.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(bare ? 0 : 14)
        .background { if !bare { RoundedRectangle(cornerRadius: 16).fill(Ink.card) } }
        .overlay { if !bare { RoundedRectangle(cornerRadius: 16).strokeBorder(Ink.hairline) } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(value == "—" ? Words.notReached : "\(value) \(unit ?? "")"))
    }
}
