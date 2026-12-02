import AppKit
import SwiftUI

struct SettingsView: View {
    @Bindable var preferences: PetPreferences
    @Bindable var playback: PetPlayback
    @Bindable var loginLaunch: LoginLaunchManager

    let resetPosition: () -> Void
    let nudgePosition: (CGFloat, CGFloat) -> Void

    private var clickThroughHelpText: String {
        let mouseHelp = "Bu seçenek açıkken maskotu fareyle hareket ettiremez veya tıklayamazsın. Fareyle etkileşimi geri açmak için Davranış sekmesinde “Tıklamaları alttaki uygulamaya geçir” seçeneğini kapat."
        guard preferences.clickAnimation else { return mouseHelp }
        return "Bu seçenek açıkken maskotu fareyle hareket ettiremez veya tıklayamazsın. Maskotu gösterdikten sonra tıklama tepkisini menü çubuğundaki “Maskot tepki versin” komutuyla başlatabilirsin. Fareyle etkileşimi geri açmak için Davranış sekmesinde “Tıklamaları alttaki uygulamaya geçir” seçeneğini kapat."
    }

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12)]

    var body: some View {
        VStack(spacing: 12) {
            TabView {
                mascot.tabItem { Label("Maskot", systemImage: "pawprint") }
                appearance.tabItem { Label("Görünüm", systemImage: "slider.horizontal.3") }
                animations.tabItem { Label("Animasyon", systemImage: "sparkles") }
                behavior.tabItem { Label("Davranış", systemImage: "macwindow") }
            }
            Button("Görünüm ve davranış ayarlarını sıfırla") { preferences.isShowingResetConfirmation = true }
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(16)
        .frame(width: 490, height: 430)
        .confirmationDialog(
            "Görünüm ve davranış ayarları sıfırlansın mı?",
            isPresented: $preferences.isShowingResetConfirmation,
            titleVisibility: .visible
        ) {
            Button("Ayarları sıfırla", role: .destructive) { preferences.resetOptions() }
            Button("Vazgeç", role: .cancel) { }
        } message: {
            Text("Tüm görünüm ve davranış ayarların varsayılan değerlerine döner.")
        }
    }

    private var mascot: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Maskotunu seç")
                .font(.title2.weight(.semibold))

            Text("Seçimin bu Mac’te saklanır.")
                .foregroundStyle(.secondary)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(PetCatalog.pets) { pet in
                    Button {
                        preferences.selectedPetID = pet.id
                    } label: {
                        VStack(spacing: 10) {
                            PetSprite(pet: pet, frame: 0)
                                .frame(width: 56)
                                .frame(height: 56)
                            Text(pet.name).font(.headline)
                        }
                        .frame(maxWidth: .infinity, minHeight: 112)
                        .background {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(preferences.selectedPetID == pet.id ? Color.accentColor.opacity(0.12) : Color(nsColor: .controlBackgroundColor))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(preferences.selectedPetID == pet.id ? Color.accentColor : Color(nsColor: .separatorColor).opacity(0.45), lineWidth: preferences.selectedPetID == pet.id ? 2 : 1)
                        }
                        .overlay(alignment: .topTrailing) {
                            if preferences.selectedPetID == pet.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(.white, Color.accentColor)
                                    .padding(8)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(pet.name) maskotunu seç")
                    .accessibilityAddTraits(preferences.selectedPetID == pet.id ? [.isSelected] : [])
                    .accessibilityValue(preferences.selectedPetID == pet.id ? "Seçili" : "Seçili değil")
                }
            }

            Toggle("Maskotu masaüstünde göster", isOn: $preferences.isPetVisible)
                .padding(.top, 4)
        }
        .padding(24)
        .frame(maxHeight: .infinity, alignment: .topLeading)
    }

    private var appearance: some View {
        Form {
            LabeledContent("Boyut") {
                Slider(value: $preferences.size, in: 48...280, step: 4) {
                    Text("Maskot boyutu")
                }
                Text("\(Int(preferences.size)) pt").monospacedDigit()
            }
            LabeledContent("Opaklık") {
                Slider(value: $preferences.opacity, in: 0.25...1, step: 0.05) {
                    Text("Maskot opaklığı")
                }
                Text(preferences.opacity, format: .percent.precision(.fractionLength(0)))
                    .monospacedDigit()
            }
            Button("Maskotun konumunu sıfırla", action: resetPosition)
            Section("Maskot konumu") {
                Text("Sürüklemeden taşımak için yön düğmelerini kullan. Her basış maskotu 20 punto hareket ettirir.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !preferences.isPetVisible {
                    Text("Taşımak için önce maskotu masaüstünde göster.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                VStack(spacing: 8) {
                    positionButton("Yukarı", symbol: "arrow.up", dx: 0, dy: 20)
                    HStack(spacing: 8) {
                        positionButton("Sola", symbol: "arrow.left", dx: -20, dy: 0)
                        positionButton("Sağa", symbol: "arrow.right", dx: 20, dy: 0)
                    }
                    positionButton("Aşağı", symbol: "arrow.down", dx: 0, dy: -20)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .formStyle(.grouped)
    }

    private func positionButton(_ label: String, symbol: String, dx: CGFloat, dy: CGFloat) -> some View {
        Button { nudgePosition(dx, dy) } label: {
            Image(systemName: symbol)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .disabled(!preferences.isPetVisible)
        .accessibilityLabel("Maskotu \(label.lowercased()) taşı")
        .accessibilityHint("Maskotu 20 punto \(label.lowercased()) taşır.")
    }

    private var animations: some View {
        let pet = PetCatalog.pet(id: preferences.selectedPetID)
        return Form {
            Section("Genel") {
                Toggle("Boşta hareket etsin", isOn: $preferences.idleAnimation)
                Text("Maskot boşta dururken yaptığı hareketleri kontrol eder. Uyku ve Spotify animasyonları kendi ayarlarından yönetilir.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle("Tıklamaya tepki versin", isOn: $preferences.clickAnimation)
                    .disabled(preferences.clickThrough)
                Text("Tıklama tepkisini kontrol eder; dolaşma ve sürüklerken koşma ayarlarından bağımsızdır.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if pet.id == "louis" {
                Section("Louis") {
                    Toggle("Spotify çalarken Louis müzik dinlesin", isOn: $preferences.spotifyMusicMode)
                    if preferences.spotifyMusicMode {
                        HStack(alignment: .firstTextBaseline) {
                            Text(playback.spotifyStatus.message)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer(minLength: 8)
                            if playback.spotifyStatus.canRetry {
                                Button("Yeniden dene", action: playback.retrySpotifyCheck)
                            }
                        }
                        if playback.spotifyStatus == .permissionDenied {
                            Button("Sistem Ayarları’nı aç", action: openSystemSettings)
                        }
                    }
                    if playback.spotifyStatus != .permissionDenied && playback.spotifyStatus != .error {
                        Text("Yalnızca oynatma durumu kontrol edilir. Spotify açıkken macOS erişim izni isteyebilir.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Picker("Tıklama tepkisi", selection: louisReaction) {
                        Text("El salla").tag(0)
                        Text("Zıpla").tag(1)
                        Text("Sırayla değiştir").tag(2)
                    }
                    .disabled(!preferences.clickAnimation || preferences.clickThrough)
                    Toggle("Sürüklerken koşsun", isOn: $preferences.louisRunsOnDrag)
                        .disabled(preferences.clickThrough)
                    Toggle("2,5 dakika dokunulmayınca uyusun", isOn: $preferences.louisSleeps)
                }
            }

            Section("Hız") {
                LabeledContent("Oynatma") {
                    Slider(value: $preferences.animationSpeed, in: 0.5...2, step: 0.25) {
                        Text("Animasyon hızı")
                    }
                    Text(preferences.animationSpeed, format: .number)
                        .monospacedDigit()
                    Text("×")
                }
            }

            if preferences.clickThrough {
                Section {
                    Text(clickThroughHelpText)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }

    private var louisReaction: Binding<Int> {
        Binding(
            get: { preferences.louisMixesReactions ? 2 : (preferences.louisJumps ? 1 : 0) },
            set: { value in
                preferences.louisMixesReactions = value == 2
                if value != 2 { preferences.louisJumps = value == 1 }
            }
        )
    }

    private func openSystemSettings() {
        guard let settingsURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.systempreferences") else { return }
        _ = NSWorkspace.shared.open(settingsURL)
    }

    private var behavior: some View {
        Form {
            Section("Louly") {
                Toggle("Mac’e giriş yaptığımda Louly’yi aç", isOn: Binding(
                    get: { loginLaunch.status.isEnabled },
                    set: { loginLaunch.setEnabled($0) }
                ))
                Text(loginLaunch.failureMessage ?? loginLaunch.status.message)
                    .font(.caption)
                    .foregroundStyle(loginLaunch.failureMessage == nil ? Color.secondary : Color.red)
                if loginLaunch.status == .requiresApproval {
                    Button("Giriş Öğeleri ayarlarını aç", action: loginLaunch.openLoginItemsSettings)
                }
            }
            Toggle("Diğer pencerelerin üstünde tut", isOn: $preferences.alwaysOnTop)
            Toggle("Tüm Spaces masaüstlerinde göster", isOn: $preferences.allSpaces)
            Toggle("Tıklamaları alttaki uygulamaya geçir", isOn: $preferences.clickThrough)
            if preferences.selectedPetID == "louis" {
                Toggle("Louis kendi kendine dolaşsın", isOn: $preferences.louisRoams)
            }
            Toggle("Louly açıldığında ayarları göster", isOn: $preferences.showSettingsOnLaunch)
            if preferences.clickThrough {
                Text(clickThroughHelpText)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear(perform: loginLaunch.refresh)
    }
}
