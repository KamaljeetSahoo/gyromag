import GyromagKit
import SwiftUI

/// Settings, from the gear: the unit speed reads in, and whether taps play. Each a row as Apple's
/// Settings draws one: a drawn tile showing the state, the title, a picker or a switch, a line
/// under the group. A change applies the moment it is made.
struct SettingsView: View {
    let onClose: () -> Void

    @Environment(AppModel.self) private var app
    @AppStorage(UnitChoice.key) private var unitsRaw = UnitChoice.device.rawValue
    @AppStorage(HapticsChoice.key) private var hapticsRaw = HapticsChoice.on.rawValue
    @AppStorage(MeterLook.key) private var lookRaw = MeterLook.dot.rawValue

    private var look: MeterLook { MeterLook(rawValue: lookRaw) ?? .dot }

    private var choice: UnitChoice { UnitChoice(rawValue: unitsRaw) ?? .device }

    private var hapticsOn: Binding<Bool> {
        Binding(
            get: { HapticsChoice(rawValue: hapticsRaw)?.isOn ?? true },
            set: { hapticsRaw = HapticsChoice(on: $0).rawValue }
        )
    }

    var body: some View {
        ScrollViewReader { scroller in
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(Words.settings)
                        .displayTitle()
                        .riseIn()
                    VStack(alignment: .leading, spacing: 8) {
                        SettingRow(title: Words.meter) { size in
                            LookPictogram(look: look, size: size)
                        } control: {
                            lookMenu
                        }
                        .card(radius: 20)
                        SettingFooter(Words.meterWhat)
                    }
                    .riseIn(delay: 0.03)
                    VStack(alignment: .leading, spacing: 8) {
                        SettingRow(title: Words.units) { size in
                            SpeedoPictogram(unit: choice.resolved(), size: size)
                        } control: {
                            unitMenu
                        }
                        .card(radius: 20)
                        SettingFooter(Words.deviceUses(SpeedUnit.device()))
                    }
                    .riseIn(delay: 0.05)
                    VStack(alignment: .leading, spacing: 8) {
                        SettingRow(title: Words.haptics) { size in
                            HapticsPictogram(on: hapticsOn.wrappedValue, size: size)
                        } control: {
                            Toggle(Words.haptics, isOn: hapticsOn)
                                .labelsHidden()
                                .tint(Ink.secondary)
                        }
                        .card(radius: 20)
                        SettingFooter(Words.hapticsWhat)
                    }
                    .riseIn(delay: 0.08)
                    TechnicalDetails(cells: details, scroller: scroller)
                        .riseIn(delay: 0.11)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 24)
            }
        }
        .scrollIndicators(.hidden)
        .safeAreaBar(edge: .top) { CloseBar(action: onClose) }
        .background(Ink.background)
        .sensoryFeedback(Feel.choice, trigger: unitsRaw)
        .sensoryFeedback(Feel.choice, trigger: lookRaw)
        .sensoryFeedback(trigger: hapticsRaw) { _, now in now == HapticsChoice.on.rawValue ? Feel.switchedOn : nil }
    }

    private var lookMenu: some View {
        Menu {
            Picker(Words.meter, selection: $lookRaw) {
                ForEach(MeterLook.allCases, id: \.rawValue) { look in
                    Text(look.title).tag(look.rawValue)
                }
            }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(look.title)
                    .font(.body)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.footnote.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Ink.secondary)
            .contentShape(.rect)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .accessibilityLabel(Text(Words.meter))
        .accessibilityValue(Text(look.title))
    }

    /// The chosen unit with the system's chevrons, the three choices ticked under it when tapped.
    private var unitMenu: some View {
        let value = choice == .device ? "Automatic" : choice.title
        return Menu {
            Picker(Words.units, selection: $unitsRaw) {
                Text("Automatic").tag(UnitChoice.device.rawValue)
                Text(UnitChoice.kilometres.title).tag(UnitChoice.kilometres.rawValue)
                Text(UnitChoice.miles.title).tag(UnitChoice.miles.rawValue)
            }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(value)
                    .font(.body)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.footnote.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Ink.secondary)
            .contentShape(.rect)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .accessibilityLabel(Text(Words.units))
        .accessibilityValue(Text(value))
    }

    private var details: [(key: String, value: String)] {
        let info = Bundle.main.infoDictionary ?? [:]
        return [
            ("Version", info["CFBundleShortVersionString"] as? String ?? "—"),
            ("Build", info["CFBundleVersion"] as? String ?? "—"),
            ("Readings", "50 a second"),
            ("Drives kept", "\(app.drives.count)"),
            ("Folder", "On My iPhone › Gyromag › \(app.driveFolderName)"),
            ("Readings come from", app.isDemo ? "A scripted drive" : "This iPhone"),
        ]
    }
}
