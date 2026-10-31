import GyromagKit
import SwiftUI

/// The drives kept, newest first: each a row with its trace, its name and when, its top speed.
struct DrivesView: View {
    let onClose: () -> Void

    @Environment(AppModel.self) private var app
    @State private var path: [Drive] = []
    /// Half way up for the list; the whole screen once a drive is open.
    @State private var detent: PresentationDetent = .medium
    private var units = Units()

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if app.drives.isEmpty {
                    empty
                } else {
                    list
                }
            }
            .background(Ink.background)
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaBar(edge: .top) { CloseBar(action: onClose) }
            .navigationDestination(for: Drive.self) { drive in
                ResultView(drive: drive, inList: true, onClose: { path.removeAll() })
            }
        }
        .tint(Ink.primary)
        .presentationDetents([.medium, .large], selection: $detent)
        .onChange(of: path.isEmpty) { _, empty in
            if !empty { detent = .large }
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(Words.drives)
                .displayTitle()
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 4)
                .riseIn()
            List {
                ForEach(app.drives) { drive in
                    NavigationLink(value: drive) {
                        DriveRow(drive: drive, unit: units.unit)
                    }
                    .listRowBackground(Ink.background)
                    .listRowSeparatorTint(Ink.hairline)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            withAnimation(.smooth) { app.delete(drive) }
                        } label: {
                            Label(Words.delete, systemImage: "trash")
                        }
                    }
                }
                Text(Words.staysOnPhone)
                    .font(.footnote)
                    .foregroundStyle(Ink.secondary)
                    .listRowBackground(Ink.background)
                    .listRowSeparator(.hidden)
                    .padding(.top, 4)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .contentMargins(.horizontal, 20, for: .scrollContent)
        }
        .sensoryFeedback(Feel.aside, trigger: app.deletions)
    }

    private var empty: some View {
        VStack(spacing: 14) {
            Spacer()
            GBallPictogram(size: 96)
            Text(Words.noDrives)
                .font(.cardTitle)
            Text(Words.noDrivesNote)
                .font(.subheadline)
                .foregroundStyle(Ink.secondary)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .riseIn()
    }
}

/// One drive in the list.
struct DriveRow: View {
    let drive: Drive
    let unit: SpeedUnit

    @ScaledMetric(relativeTo: .body) private var tile: CGFloat = 48

    var body: some View {
        HStack(spacing: 14) {
            GTrace(samples: drive.samples, peak: drive.stats.peakPoint, showsRings: false)
                .padding(5)
                .frame(width: tile, height: tile)
                .background(Ink.well, in: .rect(cornerRadius: tile * 0.28))
                .overlay(RoundedRectangle(cornerRadius: tile * 0.28).strokeBorder(Ink.hairline))
            VStack(alignment: .leading, spacing: 3) {
                Text(drive.name)
                    .font(.row)
                Text(Formatting.when(drive.started))
                    .font(.footnote)
                    .foregroundStyle(Ink.secondary)
            }
            Spacer(minLength: 8)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(Formatting.speed(drive.stats.topSpeed, unit))
                    .font(.callout.weight(.semibold).monospacedDigit())
                Text(unit.label)
                    .font(.caption)
                    .foregroundStyle(Ink.secondary)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(drive.name), \(Formatting.when(drive.started)), top speed \(Formatting.speed(drive.stats.topSpeed, unit)) \(unit.label)"))
    }
}
