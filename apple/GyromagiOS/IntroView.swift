import GyromagKit
import SwiftUI

/// How it works, in three pictures: shown once on first launch, and again from the ? on the meter.
struct IntroView: View {
    let firstTime: Bool
    let onDone: () -> Void

    @ScaledMetric(relativeTo: .body) private var well: CGFloat = 84

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(Words.howTo)
                    .displayTitle()
                    .riseIn()
                Text(Words.introNote)
                    .font(.subheadline)
                    .foregroundStyle(Ink.secondary)
                    .padding(.top, 8)
                    .riseIn(delay: 0.05)
                VStack(spacing: 12) {
                    IntroRow(title: Words.introMount, note: Words.introMountNote) { MountPictogram(size: well) }
                        .riseIn(delay: 0.1)
                    IntroRow(title: Words.introDrive, note: Words.introDriveNote) { RoadPictogram(size: well) }
                        .riseIn(delay: 0.18)
                    IntroRow(title: Words.introWatch, note: Words.introWatchNote) { GBallPictogram(size: well) }
                        .riseIn(delay: 0.26)
                }
                .padding(.top, 28)
                Text(Words.introSafety)
                    .font(.footnote)
                    .foregroundStyle(Ink.secondary)
                    .padding(.top, 20)
                    .riseIn(delay: 0.3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 12)
        }
        .scrollIndicators(.hidden)
        .safeAreaBar(edge: .top) {
            if !firstTime { CloseBar(action: onDone) }
        }
        .safeAreaBar(edge: .bottom) {
            BottomBar {
                PrimaryButton(title: firstTime ? Words.start : Words.gotIt, action: onDone)
            }
        }
        .background(Ink.background)
    }
}

/// One step: the picture in a well, the title, one line.
struct IntroRow<Picture: View>: View {
    let title: String
    let note: String
    @ViewBuilder let picture: () -> Picture

    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var well: CGFloat = 84

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 16))
        layout {
            picture()
                .frame(width: well, height: well)
                .background(Ink.background, in: .rect(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Ink.hairline))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.cardTitle)
                Text(note)
                    .font(.subheadline)
                    .foregroundStyle(Ink.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(radius: 20)
        .accessibilityElement(children: .combine)
    }
}
