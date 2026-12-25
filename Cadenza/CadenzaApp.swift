import SwiftUI

@main
struct CadenzaApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(model.settings)
                .preferredColorScheme(.dark)
                .frame(minWidth: 1040, minHeight: 760)
        }
        .defaultSize(width: 1220, height: 860)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }

        Settings {
            SettingsView()
                .environmentObject(model)
                .environmentObject(model.settings)
                .frame(width: 520, height: 560)
        }
    }
}
