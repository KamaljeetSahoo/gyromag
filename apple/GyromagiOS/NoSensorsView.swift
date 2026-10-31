import GyromagKit
import SwiftUI

/// An iPhone without motion sensors (none ships without; the Simulator runs the scripted drive
/// instead). A picture, one line, and nothing to press because there is nothing to do.
struct NoSensorsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack {
                Spacer()
                SensorsOffPictogram(size: 150)
                Spacer()
            }
            .padding(.vertical, 30)
            .card()
            .riseIn()
            VStack(alignment: .leading, spacing: 6) {
                Text(Words.noSensors)
                    .font(.verdict)
                    .tracking(-0.5)
                    .accessibilityAddTraits(.isHeader)
                Text(Words.noSensorsNote)
                    .font(.subheadline)
                    .foregroundStyle(Ink.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .riseIn(delay: 0.05)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .background(Ink.background)
    }
}
