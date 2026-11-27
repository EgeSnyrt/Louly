import SwiftUI

@main
struct IPetApp: App {
    @NSApplicationDelegateAdaptor(PetAppDelegate.self) private var delegate
    private var preferences: PetPreferences { delegate.preferences }

    var body: some Scene {
        MenuBarExtra("iPet", systemImage: "pawprint.fill") {
            MenuBarView(
                preferences: preferences,
                openSettings: delegate.showSettings,
                checkForUpdates: delegate.checkForUpdates
            )
        }
        .menuBarExtraStyle(.window)
    }
}
