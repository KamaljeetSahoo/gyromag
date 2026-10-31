import GyromagKit
import SwiftUI

@main
struct GyromagApp: App {
    @State private var app = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .preferredColorScheme(.dark)
        }
    }
}

/// The meter, with Drives and Settings as sheets over it and a finished drive full screen.
struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("GyromagIntroSeen") private var introSeen = false

    var body: some View {
        @Bindable var app = app
        Group {
            if app.hasSensors {
                LiveView()
            } else {
                NoSensorsView()
            }
        }
        .sheet(isPresented: $app.showingDrives) {
            DrivesView(onClose: { app.showingDrives = false })
                .presentationDetents([.medium, .large])
                .presentationBackground(Ink.background)
        }
        .sheet(isPresented: $app.showingSettings) {
            SettingsView(onClose: { app.showingSettings = false })
                .presentationDetents([.medium, .large])
                .presentationBackground(Ink.background)
        }
        .sheet(isPresented: $app.showingIntro) {
            IntroView(firstTime: !introSeen, onDone: {
                introSeen = true
                app.showingIntro = false
            })
            .presentationBackground(Ink.background)
            .interactiveDismissDisabled(!introSeen)
        }
        .fullScreenCover(item: $app.result) { drive in
            NavigationStack {
                ResultView(drive: drive, onClose: { app.result = nil })
            }
            .environment(app)
            .preferredColorScheme(.dark)
        }
        .tint(Ink.primary)
        .onChange(of: scenePhase) {
            switch scenePhase {
            case .active: app.resume()
            case .background: app.pause()
            default: break
            }
        }
        .task {
            app.start()
            Demo.apply(to: app)
            if !introSeen, Demo.screen == nil { app.showingIntro = true }
        }
    }
}
