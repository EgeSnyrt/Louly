import SwiftUI

@main
struct LoulyApp: App {
    @NSApplicationDelegateAdaptor(PetAppDelegate.self) private var delegate
    private var preferences: PetPreferences { delegate.preferences }

    var body: some Scene {
        MenuBarExtra("Louly", systemImage: "pawprint.fill") {
            MenuBarView(
                preferences: preferences,
                openSettings: delegate.showSettings,
                openWelcome: delegate.showWelcome,
                checkForUpdates: delegate.checkForUpdates,
                react: delegate.reactToMenuCommand
            )
        }
        .menuBarExtraStyle(.window)
    }
}
