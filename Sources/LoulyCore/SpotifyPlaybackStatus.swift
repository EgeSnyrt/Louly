import Foundation

public enum SpotifyPlaybackStatus: Equatable, Sendable {
    case inactive
    case checking
    case playing
    case notPlaying
    case notRunning
    case permissionDenied
    case error

    public var message: String {
        switch self {
        case .inactive: "Louly görünürken Spotify durumu denetlenir."
        case .checking: "Spotify durumu denetleniyor…"
        case .playing: "Spotify çalıyor."
        case .notPlaying: "Spotify açık, ancak çalmıyor."
        case .notRunning: "Spotify açık değil."
        case .permissionDenied: "Louly'nin Spotify'ı denetleme izni yok. Sistem Ayarları > Gizlilik ve Güvenlik > Otomasyon > Louly bölümünden Spotify iznini açın."
        case .error: "Spotify durumu okunamadı."
        }
    }

    public var canRetry: Bool { self == .permissionDenied || self == .error }

    public static func classify(errorNumber: Int?, playerState: String?, hasResult: Bool = true) -> Self {
        if let errorNumber { return errorNumber == -1743 ? .permissionDenied : .error }
        guard hasResult, let playerState else { return .error }
        switch playerState {
        case "playing": return .playing
        case "paused", "stopped": return .notPlaying
        default: return .error
        }
    }
}
