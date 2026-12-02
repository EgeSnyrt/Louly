import Foundation

public enum LoginLaunchStatus: Equatable, Sendable {
    case notRegistered
    case enabled
    case requiresApproval
    case unavailable

    public var isEnabled: Bool { self == .enabled }

    public var message: String {
        switch self {
        case .notRegistered:
            "Louly şu anda girişte açılmıyor."
        case .enabled:
            "Louly, Mac’e giriş yaptığında açılacak."
        case .requiresApproval:
            "Louly’nin girişte açılması için Giriş Öğeleri ayarlarında onay gerekiyor."
        case .unavailable:
            "macOS Louly’yi uygulama olarak bulamadı. Louly’yi Uygulamalar klasöründen açıp yeniden dene."
        }
    }

    public static let registrationFailureMessage =
        "macOS bu ayarı kaydedemedi. Sistem Ayarları > Genel > Giriş Öğeleri bölümünü kontrol edip yeniden dene."
}
