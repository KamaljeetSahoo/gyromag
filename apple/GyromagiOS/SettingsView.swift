import GyromagKit
import SwiftUI

/// Settings, from the gear: the view, the small extras, the unit, the taps. Each a row as
/// Apple's Settings draws one: a drawn tile showing the state, the title, a picker or a switch,
/// a line under the group. A change applies the moment it is made. The version sits quietly at
/// the foot.
struct SettingsView: View {
    let onClose: () -> Void

    @Environment(AppModel.self) private var app
    @AppStorage(ViewChoice.key) private var viewRaw = ViewChoice.standard.rawValue
    @AppStorage("GyromagClock") private var clockOn = false
    @AppStorage("GyromagLevel") private var levelOn = true
    @AppStorage(UnitChoice.key) private var unitsRaw = UnitChoice.device.rawValue
    @AppStorage(HapticsChoice.key) private var hapticsRaw = HapticsChoice.on.rawValue

    private var view: ViewChoice { ViewChoice(rawValue: viewRaw) ?? .standard }
    private var choice: UnitChoice { UnitChoice(rawValue: unitsRaw) ?? .device }

    private var hapticsOn: Binding<Bool> {
        Binding(
            get: { HapticsChoice(rawValue: hapticsRaw)?.isOn ?? true },
            set: { hapticsRaw = HapticsChoice(on: $0).rawValue }
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(Words.settings)
                    .displayTitle()
                    .riseIn()
                group(delay: 0.03, footer: Words.viewWhat) {
                    SettingRow(title: Words.view) { size in
                        ViewPictogram(advanced: view.isAdvanced, size: size)
                    } control: {
                        menu(value: view.title, label: Words.view) {
                            Picker(Words.view, selection: $viewRaw) {
                                ForEach(ViewChoice.allCases, id: \.rawValue) { Text($0.title).tag($0.rawValue) }
                            }
                        }
                    }
                }
                if !view.isAdvanced {
                    group(delay: 0.05, footer: Words.clockWhat) {
                        SettingRow(title: Words.clock) { size in
                            ClockPictogram(on: clockOn, size: size)
                        } control: {
                            Toggle(Words.clock, isOn: $clockOn)
                                .labelsHidden()
                                .tint(Ink.secondary)
                        }
                    }
                }
                group(delay: 0.07, footer: Words.levelWhat) {
                    SettingRow(title: Words.level) { size in
                        LevelPictogram(on: levelOn, size: size)
                    } control: {
                        Toggle(Words.level, isOn: $levelOn)
                            .labelsHidden()
                            .tint(Ink.secondary)
                    }
                }
                group(delay: 0.09, footer: Words.deviceUses(SpeedUnit.device())) {
                    SettingRow(title: Words.units) { size in
                        SpeedoPictogram(unit: choice.resolved(), size: size)
                    } control: {
                        menu(value: choice == .device ? "Automatic" : choice.title, label: Words.units) {
                            Picker(Words.units, selection: $unitsRaw) {
                                Text("Automatic").tag(UnitChoice.device.rawValue)
                                Text(UnitChoice.kilometres.title).tag(UnitChoice.kilometres.rawValue)
                                Text(UnitChoice.miles.title).tag(UnitChoice.miles.rawValue)
                            }
                        }
                    }
                }
                group(delay: 0.11, footer: Words.hapticsWhat) {
                    SettingRow(title: Words.haptics) { size in
                        HapticsPictogram(on: hapticsOn.wrappedValue, size: size)
                    } control: {
                        Toggle(Words.haptics, isOn: hapticsOn)
                            .labelsHidden()
                            .tint(Ink.secondary)
                    }
                }
                Text(version)
                    .font(.footnote)
                    .foregroundStyle(Ink.tertiary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                    .riseIn(delay: 0.13)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .safeAreaBar(edge: .top) { CloseBar(action: onClose) }
        .background(Ink.background)
        .animation(.smooth(duration: 0.3), value: view)
        .sensoryFeedback(Feel.choice, trigger: unitsRaw)
        .sensoryFeedback(Feel.choice, trigger: viewRaw)
        .sensoryFeedback(Feel.choice, trigger: clockOn)
        .sensoryFeedback(Feel.choice, trigger: levelOn)
        .sensoryFeedback(trigger: hapticsRaw) { _, now in now == HapticsChoice.on.rawValue ? Feel.switchedOn : nil }
    }

    private func group<Row: View>(delay: Double, footer: String, @ViewBuilder row: () -> Row) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            row()
                .card(radius: 20)
            SettingFooter(footer)
        }
        .riseIn(delay: delay)
    }

    /// A value with the system's chevrons; the choices ticked under it when tapped.
    private func menu<Choices: View>(value: String, label: String, @ViewBuilder choices: () -> Choices) -> some View {
        Menu {
            choices()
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
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text(value))
    }

    private var version: String {
        let info = Bundle.main.infoDictionary ?? [:]
        let v = info["CFBundleShortVersionString"] as? String ?? "—"
        let b = info["CFBundleVersion"] as? String ?? "—"
        return "\(Words.appName) \(v) (\(b))" + (app.isDemo ? " · \(Words.demo)" : "")
    }
}
