import SwiftUI

struct SettingsView: View {
    @Bindable var preferences: PetPreferences

    let resetPosition: () -> Void

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12)]

    var body: some View {
        VStack(spacing: 12) {
            TabView {
                mascot.tabItem { Label("Maskot", systemImage: "pawprint") }
                appearance.tabItem { Label("Görünüm", systemImage: "slider.horizontal.3") }
                animations.tabItem { Label("Animasyon", systemImage: "sparkles") }
                behavior.tabItem { Label("Davranış", systemImage: "macwindow") }
            }
            Button("Varsayılan ayarlara dön") { preferences.resetOptions() }
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(16)
        .frame(width: 490, height: 430)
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
                        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 14))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(preferences.selectedPetID == pet.id ? Color.accentColor : .clear, lineWidth: 2)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(pet.name) maskotunu seç")
                    .accessibilityAddTraits(preferences.selectedPetID == pet.id ? .isSelected : [])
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
        }
        .formStyle(.grouped)
    }

    private var animations: some View {
        let pet = PetCatalog.pet(id: preferences.selectedPetID)
        return Form {
            Toggle("Bekleme animasyonu", isOn: $preferences.idleAnimation)
            Toggle("Tıklama animasyonu", isOn: $preferences.clickAnimation)
                .disabled(preferences.clickThrough)
            if pet.id == "louis" {
                Toggle("Spotify çalarken Louis müzik dinlesin", isOn: $preferences.spotifyMusicMode)
                Text("Yalnızca oynatma durumu kontrol edilir. Spotify açıkken macOS erişim izni isteyebilir.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker("Louis’nin tıklama tepkisi", selection: louisReaction) {
                    Text("El salla").tag(0)
                    Text("Zıpla").tag(1)
                    Text("Sırayla değiştir").tag(2)
                }
                .disabled(!preferences.clickAnimation || preferences.clickThrough)
                Toggle("Sürüklerken koşsun", isOn: $preferences.louisRunsOnDrag)
                    .disabled(preferences.clickThrough)
                Toggle("2,5 dakika dokunulmayınca uyusun", isOn: $preferences.louisSleeps)
            }
            LabeledContent("Oynatma hızı") {
                Slider(value: $preferences.animationSpeed, in: 0.5...2, step: 0.25) {
                    Text("Animasyon hızı")
                }
                Text(preferences.animationSpeed, format: .number)
                    .monospacedDigit()
                Text("×")
            }
            if preferences.clickThrough {
                Text("Bu seçenek açıkken maskotla etkileşemez veya maskotu hareket ettiremezsin. Kapatmak için menü çubuğundaki Louly simgesine tıkla, “Maskotları ve ayarları aç…” seçeneğini seç ve Davranış bölümünde “Tıklamaları alttaki uygulamaya geçir” seçeneğini kapat.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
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

    private var behavior: some View {
        Form {
            Toggle("Diğer pencerelerin üstünde tut", isOn: $preferences.alwaysOnTop)
            Toggle("Tüm Spaces masaüstlerinde göster", isOn: $preferences.allSpaces)
            Toggle("Tıklamaları alttaki uygulamaya geçir", isOn: $preferences.clickThrough)
            if preferences.selectedPetID == "louis" {
                Toggle("Louis kendi kendine dolaşsın", isOn: $preferences.louisRoams)
            }
            Toggle("Louly açıldığında ayarları göster", isOn: $preferences.showSettingsOnLaunch)
            if preferences.clickThrough {
                Text("Bu seçenek açıkken maskotla etkileşemez veya maskotu hareket ettiremezsin. Kapatmak için menü çubuğundaki Louly simgesine tıkla, “Maskotları ve ayarları aç…” seçeneğini seç ve Davranış bölümünde bu seçeneği kapat.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
