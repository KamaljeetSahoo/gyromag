import GyromagKit
import SwiftUI

// A setting as Apple's Settings app draws one: a drawn tile on the left that shows the state and
// reacts when it changes, the title, the control on the right, and a line under the group saying
// what there is to say. Rows sit in the house's solid cards; nothing here is glass.

/// A setting's tile: its drawn picture in a grey rounded square.
struct SettingTile<Picture: View>: View {
    var size: CGFloat = 44
    @ViewBuilder let picture: () -> Picture

    var body: some View {
        picture()
            .frame(width: size, height: size)
            .background(Ink.guide, in: .rect(cornerRadius: size * 0.28))
            .accessibilityHidden(true)
    }
}

/// One setting: the tile, the title, the control on the right. When the three will not sit on
/// one line, the control drops under the title, as Settings' own rows do.
struct SettingRow<Picture: View, Control: View>: View {
    let title: String
    @ViewBuilder let picture: (CGFloat) -> Picture
    @ViewBuilder let control: () -> Control

    @ScaledMetric(relativeTo: .body) private var tile: CGFloat = 44
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                stacked
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 14) {
                        tileAndTitle
                            .fixedSize(horizontal: true, vertical: false)
                        Spacer(minLength: 12)
                        control()
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    stacked
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 12) {
            tileAndTitle
            control()
                .padding(.leading, tile + 14)
        }
    }

    private var tileAndTitle: some View {
        HStack(spacing: 14) {
            SettingTile(size: tile) { picture(tile) }
            Text(title)
                .font(.body)
                .foregroundStyle(Ink.primary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true)
        }
    }
}

/// The line under a group of settings.
struct SettingFooter: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(Ink.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16)
    }
}

/// The view and the small choices, as read by the meter, the result and their rows in Settings:
/// a change redraws them at once. The app opens in the view chosen last.
struct Prefs: DynamicProperty {
    @AppStorage(ViewChoice.key) private var viewRaw = ViewChoice.standard.rawValue
    @AppStorage("GyromagClock") private var clockOn = false
    @AppStorage("GyromagLevel") private var levelOn = true

    var view: ViewChoice { ViewChoice(rawValue: viewRaw) ?? .standard }
    var advanced: Bool { view.isAdvanced }
    var clock: Bool { clockOn }
    var level: Bool { levelOn }
}

/// The units setting, as read by every view that shows a speed: a change in Settings redraws
/// them at once.
struct Units: DynamicProperty {
    @AppStorage(UnitChoice.key) private var raw = UnitChoice.device.rawValue

    var choice: UnitChoice { UnitChoice(rawValue: raw) ?? .device }
    var unit: SpeedUnit { choice.resolved() }
}
