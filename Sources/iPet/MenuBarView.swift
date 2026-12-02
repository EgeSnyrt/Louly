import SwiftUI

struct MenuBarView: View {
    @Bindable var preferences: PetPreferences
    let openSettings: () -> Void
    let openWelcome: () -> Void
    let checkForUpdates: () -> Void
    let react: () -> Void

    private var reactionDisabledHelp: String? {
        guard preferences.isPetVisible else {
            return "Tepki vermesi için önce maskotu göster."
        }
        guard !preferences.clickAnimation else { return nil }
        if preferences.clickThrough {
            return "Önce “Maskotları ve ayarları aç…” bölümünde Davranış sekmesinden tıklama geçişini kapat; ardından Animasyon sekmesinde tıklama tepkisini aç."
        }
        return "Tepkiyi açmak için “Maskotları ve ayarları aç…” bölümünde Animasyon sekmesinden tıklama tepkisini aç."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Louly", systemImage: "pawprint.fill")
                .font(.headline)

            Toggle("Maskotu göster", isOn: $preferences.isPetVisible)

            Button("Maskot tepki versin", action: react)
                .disabled(!preferences.isPetVisible || !preferences.clickAnimation)
                .keyboardShortcut("r", modifiers: [.command, .option])
                .accessibilityHint(reactionDisabledHelp == nil ? "" : "Durum açıklaması hemen aşağıda.")
            if let reactionDisabledHelp {
                Text(reactionDisabledHelp)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button("Maskotları ve ayarları aç…") {
                openSettings()
            }

            Button("Louly’yi yeniden tanıt…", action: openWelcome)
                .accessibilityLabel("Louly’yi yeniden tanıt")
                .accessibilityHint("Hoş geldin penceresini yeniden açar.")

            Button("Güncellemeleri denetle…", action: checkForUpdates)

            Divider()

            Button("Louly’den çık") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding(16)
        .frame(width: 260)
    }
}
