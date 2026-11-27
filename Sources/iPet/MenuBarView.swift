import SwiftUI

struct MenuBarView: View {
    @Bindable var preferences: PetPreferences
    let openSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("iPet", systemImage: "pawprint.fill")
                .font(.headline)

            Toggle("Maskotu göster", isOn: $preferences.isPetVisible)

            Button("Maskotları ve ayarları aç…") {
                openSettings()
            }

            Divider()

            Button("iPet’ten çık") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding(16)
        .frame(width: 260)
    }
}
