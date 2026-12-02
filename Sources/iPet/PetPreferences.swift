import Foundation
import Observation

@MainActor
@Observable
final class PetPreferences {
    var isShowingResetConfirmation = false
    private enum Keys {
        static let selectedPetID = "selectedPetID"
        static let isPetVisible = "isPetVisible"
        static let hasSeenWelcome = "hasSeenWelcome"
    }

    @ObservationIgnored var visibilityChanged: (() -> Void)?
    private let defaults: UserDefaults

    var windowOrigin: CGPoint? {
        get {
            guard let coordinates = defaults.array(forKey: "windowOrigin") as? [Double],
                  coordinates.count == 2, coordinates.allSatisfy(\.isFinite) else { return nil }
            return CGPoint(x: coordinates[0], y: coordinates[1])
        }
        set {
            defaults.set(newValue.map { [Double($0.x), Double($0.y)] }, forKey: "windowOrigin")
        }
    }

    var selectedPetID: String {
        didSet {
            defaults.set(selectedPetID, forKey: Keys.selectedPetID)
            spotifyOptionsChanged?()
            roamingOptionsChanged?()
        }
    }

    var isPetVisible: Bool {
        didSet {
            defaults.set(isPetVisible, forKey: Keys.isPetVisible)
            visibilityChanged?()
        }
    }

    @ObservationIgnored var windowOptionsChanged: (() -> Void)?
    @ObservationIgnored var spotifyOptionsChanged: (() -> Void)?
    @ObservationIgnored var roamingOptionsChanged: (() -> Void)?

    var spotifyMusicMode: Bool {
        didSet {
            defaults.set(spotifyMusicMode, forKey: "spotifyMusicMode")
            spotifyOptionsChanged?()
        }
    }

    var size: Double {
        didSet {
            defaults.set(size, forKey: "size")
            windowOptionsChanged?()
        }
    }

    var opacity: Double {
        didSet {
            defaults.set(opacity, forKey: "opacity")
            windowOptionsChanged?()
        }
    }

    var alwaysOnTop: Bool {
        didSet {
            defaults.set(alwaysOnTop, forKey: "alwaysOnTop")
            windowOptionsChanged?()
        }
    }

    var allSpaces: Bool {
        didSet {
            defaults.set(allSpaces, forKey: "allSpaces")
            windowOptionsChanged?()
        }
    }

    var clickThrough: Bool {
        didSet {
            defaults.set(clickThrough, forKey: "clickThrough")
            windowOptionsChanged?()
        }
    }

    var idleAnimation: Bool {
        didSet {
            defaults.set(idleAnimation, forKey: "idleAnimation")
        }
    }

    var clickAnimation: Bool {
        didSet {
            defaults.set(clickAnimation, forKey: "clickAnimation")
        }
    }

    var louisRoams: Bool {
        didSet {
            defaults.set(louisRoams, forKey: "louisRoams")
            roamingOptionsChanged?()
        }
    }

    var louisSleeps: Bool {
        didSet { defaults.set(louisSleeps, forKey: "louisSleeps") }
    }

    var louisRunsOnDrag: Bool {
        didSet { defaults.set(louisRunsOnDrag, forKey: "louisRunsOnDrag") }
    }

    var louisMixesReactions: Bool {
        didSet { defaults.set(louisMixesReactions, forKey: "louisMixesReactions") }
    }

    var louisJumps: Bool {
        didSet { defaults.set(louisJumps, forKey: "louisJumps") }
    }

    var animationSpeed: Double {
        didSet {
            defaults.set(animationSpeed, forKey: "animationSpeed")
        }
    }

    var showSettingsOnLaunch: Bool {
        didSet {
            defaults.set(showSettingsOnLaunch, forKey: "showSettingsOnLaunch")
        }
    }

    var hasSeenWelcome: Bool {
        didSet {
            defaults.set(hasSeenWelcome, forKey: Keys.hasSeenWelcome)
        }
    }

    func resetOptions() {
        size = 112
        opacity = 1
        alwaysOnTop = true
        allSpaces = true
        clickThrough = false
        idleAnimation = true
        clickAnimation = true
        animationSpeed = 1
        louisRoams = false
        spotifyMusicMode = false
        louisSleeps = true
        louisRunsOnDrag = true
        louisMixesReactions = false
        louisJumps = false
        showSettingsOnLaunch = false
    }

    private static func number(_ defaults: UserDefaults, key: String, fallback: Double,
                               range: ClosedRange<Double>) -> Double {
        guard let value = defaults.object(forKey: key) as? Double, value.isFinite else {
            return fallback
        }
        return min(max(value, range.lowerBound), range.upperBound)
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        louisMixesReactions = defaults.object(forKey: "louisMixesReactions") as? Bool ?? false
        louisRunsOnDrag = defaults.object(forKey: "louisRunsOnDrag") as? Bool ?? true
        louisSleeps = defaults.object(forKey: "louisSleeps") as? Bool ?? true
        louisRoams = defaults.object(forKey: "louisRoams") as? Bool ?? false
        louisJumps = defaults.bool(forKey: "louisJumps")
        size = Self.number(defaults, key: "size", fallback: 112, range: 48...280)
        opacity = Self.number(defaults, key: "opacity", fallback: 1, range: 0.25...1)
        alwaysOnTop = defaults.object(forKey: "alwaysOnTop") as? Bool ?? true
        allSpaces = defaults.object(forKey: "allSpaces") as? Bool ?? true
        clickThrough = defaults.object(forKey: "clickThrough") as? Bool ?? false
        idleAnimation = defaults.object(forKey: "idleAnimation") as? Bool ?? true
        clickAnimation = defaults.object(forKey: "clickAnimation") as? Bool ?? true
        spotifyMusicMode = defaults.object(forKey: "spotifyMusicMode") as? Bool ?? false
        animationSpeed = Self.number(defaults, key: "animationSpeed", fallback: 1, range: 0.5...2)
        showSettingsOnLaunch = defaults.object(forKey: "showSettingsOnLaunch") as? Bool ?? false
        hasSeenWelcome = defaults.bool(forKey: Keys.hasSeenWelcome)
        let savedPetID = defaults.string(forKey: Keys.selectedPetID)
        selectedPetID = PetCatalog.pets.contains(where: { $0.id == savedPetID })
            ? (savedPetID ?? PetCatalog.defaultPet.id)
            : PetCatalog.defaultPet.id
        isPetVisible = defaults.object(forKey: Keys.isPetVisible) as? Bool ?? true
    }
}
