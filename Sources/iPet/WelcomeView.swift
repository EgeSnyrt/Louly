import SwiftUI

struct WelcomeView: View {
    let openSettings: () -> Void
    let dismiss: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Louly’ye hoş geldin")
                        .font(.title2.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)

                    Text("Louis masaüstünde seninle. Onu fareyle sürükleyerek taşıyabilir, menü çubuğundaki pati simgesinden gösterebilir veya gizleyebilirsin.")
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Ayarları açmak için menü çubuğundaki pati simgesini seç. Buradan maskotu, görünümünü ve davranışını değiştirebilirsin.")
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
            }

            HStack {
                Button("Kapat", action: dismiss)
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Ayarları aç", action: openSettings)
                    .keyboardShortcut(.defaultAction)
            }
                .padding(.top, 4)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}
