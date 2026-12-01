import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
final class PetPlayback {
    var reactionStart: Date?
    var visible = false
    var lastTouch = Date.now
    var direction = 0
    var isRoaming = false
    var roamDistance = 0.0
    var spotifyIsPlaying = false
    private(set) var reactionVariant = 0
    @ObservationIgnored private var spotifyMonitorTask: Task<Void, Never>?
    @ObservationIgnored private let spotifyReader = SpotifyPlaybackReader()

    func setSpotifyMonitoring(enabled: Bool) {
        guard enabled else {
            spotifyMonitorTask?.cancel()
            spotifyMonitorTask = nil
            spotifyIsPlaying = false
            return
        }
        guard spotifyMonitorTask == nil else { return }
        spotifyMonitorTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let spotifyIsRunning = NSWorkspace.shared.runningApplications.contains {
                    $0.bundleIdentifier == "com.spotify.client"
                }
                self.spotifyIsPlaying = spotifyIsRunning
                    ? await self.spotifyReader.isPlaying()
                    : false
                do {
                    try await Task.sleep(for: .seconds(3))
                } catch {
                    return
                }
            }
        }
    }

    func react() {
        reactionVariant = (reactionVariant + 1) % 4
        reactionStart = .now
    }

    func isSleeping(at date: Date, options: PetPreferences) -> Bool {
        options.louisSleeps && date.timeIntervalSince(lastTouch) >= 150
    }

    func sleepFrame(at date: Date, options: PetPreferences) -> Int {
        let sleepStartedAt = lastTouch.addingTimeInterval(150)
        let elapsed = max(0, date.timeIntervalSince(sleepStartedAt)) * options.animationSpeed
        let cycle: [(frame: Int, duration: Double)] = [
            (31, 1.0), (32, 0.8), (33, 1.0), (34, 1.8)
        ]
        let cycleDuration = cycle.reduce(0) { $0 + $1.duration }
        var phase = elapsed.truncatingRemainder(dividingBy: cycleDuration)
        for pose in cycle {
            if phase < pose.duration { return pose.frame }
            phase -= pose.duration
        }
        return 31
    }

    func frame(for pet: Pet, at date: Date, options: PetPreferences) -> Int {
        let speed = options.animationSpeed
        if pet.id == "louis" {
            if direction != 0 {
                if isRoaming {
                    let strideLength = 96.0
                    let phase = roamDistance.truncatingRemainder(dividingBy: strideLength)
                    let walkFrame = min(7, Int(phase / (strideLength / 8)))
                    let firstFrame = spotifyIsPlaying
                        ? (direction > 0 ? 59 : 67)
                        : (direction > 0 ? 35 : 43)
                    return firstFrame + walkFrame
                }
                let phase = (date.timeIntervalSinceReferenceDate * speed)
                    .truncatingRemainder(dividingBy: 0.96)
                let firstFrame = spotifyIsPlaying
                    ? (direction > 0 ? 75 : 83)
                    : (direction > 0 ? 15 : 23)
                return firstFrame + min(7, Int(max(0, phase) / 0.12))
            }
            if options.clickAnimation, let reactionStart {
                let age = date.timeIntervalSince(reactionStart) * speed
                let jumps = options.louisMixesReactions ? reactionVariant < 2 : options.louisJumps
                let frames: [Int]
                if jumps {
                    frames = reactionVariant.isMultiple(of: 2)
                        ? [10, 11, 12, 13, 14, 14]
                        : [10, 11, 12, 13, 11, 12, 13, 14]
                } else {
                    frames = reactionVariant.isMultiple(of: 2)
                        ? [6, 7, 8, 9, 9]
                        : [6, 7, 8, 7, 8, 9, 9]
                }
                if age >= 0, age < Double(frames.count) * 0.14 {
                    return frames[min(frames.count - 1, Int(age / 0.14))]
                }
            }
            if spotifyIsPlaying {
                let phase = (date.timeIntervalSinceReferenceDate * speed)
                    .truncatingRemainder(dividingBy: 1.28)
                return 51 + min(7, Int(max(0, phase) / 0.16))
            }
            guard options.idleAnimation else { return 0 }
            let phase = (date.timeIntervalSinceReferenceDate * speed).truncatingRemainder(dividingBy: 1.1)
            let boundaries = [0.28, 0.39, 0.50, 0.64, 0.78]
            return boundaries.firstIndex { phase < $0 } ?? 5
        }
        if options.clickAnimation, let reactionStart {
            let age = date.timeIntervalSince(reactionStart) * speed
            if age >= 0, age < 0.45 {
                return 5 + min(2, Int(age / 0.15))
            }
        }
        guard options.idleAnimation else { return 0 }
        let idleFrames = [0, 0, 1, 2, 3, 2, 1, 0, 4, 0]
        let phase = (date.timeIntervalSinceReferenceDate * speed).truncatingRemainder(dividingBy: 2.5)
        return idleFrames[min(9, Int(max(0, phase) * 4))]
    }
}

struct DesktopPetView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let preferences: PetPreferences
    let playback: PetPlayback

    var body: some View {
        let pet = PetCatalog.pet(id: preferences.selectedPetID)
        if playback.visible {
            Group {
                if reduceMotion {
                    PetSprite(pet: pet, frame: staticFrame(for: pet))
                } else if pet.id != "louis" && !preferences.idleAnimation && (!preferences.clickAnimation || preferences.clickThrough) {
                    PetSprite(pet: pet, frame: staticFrame(for: pet))
                } else {
                    TimelineView(.periodic(from: .now, by: 1.0 / 12)) { context in
                        if pet.id == "louis", !playback.spotifyIsPlaying,
                           playback.isSleeping(at: context.date, options: preferences) {
                            TransitioningPetSprite(pet: pet, frame: playback.sleepFrame(at: context.date, options: preferences))
                        } else {
                            TransitioningPetSprite(pet: pet, frame: playback.frame(for: pet, at: context.date, options: preferences))
                        }
                    }
                }
            }
            .frame(width: preferences.size, height: preferences.size)
            .accessibilityLabel(pet.name)
            .allowsHitTesting(false)
        }
    }

    private func staticFrame(for pet: Pet) -> Int {
        pet.id == "louis" && playback.spotifyIsPlaying ? 51 : 0
    }
}

private struct TransitioningPetSprite: View {
    let pet: Pet
    let frame: Int

    private func containsLocomotionFrame(_ frame: Int) -> Bool {
        (15...30).contains(frame) || (35...50).contains(frame) || (59...90).contains(frame)
    }

    private var isLocomotionFrame: Bool {
        containsLocomotionFrame(frame)
    }

    private var trailDirection: CGFloat {
        if (15...22).contains(frame) || (35...42).contains(frame) || (59...66).contains(frame) || (75...82).contains(frame) {
            return 1
        }
        return -1
    }

    private var frameTransition: AnyTransition {
        .asymmetric(
            insertion: .opacity,
            removal: .offset(x: -trailDirection * 2, y: 0).combined(with: .opacity)
        )
    }

    var body: some View {
        Group {
            if pet.id == "louis", isLocomotionFrame {
                PetSprite(pet: pet, frame: frame)
                    .id(frame)
                    .transition(frameTransition)
                    .animation(.linear(duration: 0.065), value: frame)
            } else {
                PetSprite(pet: pet, frame: frame)
            }
        }
    }
}

private actor SpotifyPlaybackReader {
    func isPlaying() async -> Bool {
        await Task.detached(priority: .utility) {
            guard let script = NSAppleScript(source: "tell application id \"com.spotify.client\" to get player state as string") else {
                return false
            }
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            return error == nil && result.stringValue == "playing"
        }.value
    }
}

struct PetSprite: View {
    let pet: Pet
    let frame: Int

    private static let assets: Bundle = {
        if let url = Bundle.main.resourceURL?.appendingPathComponent("iPet_iPet.bundle"),
           let bundle = Bundle(url: url) {
            return bundle
        }
        return Bundle.module
    }()

    private static let images = Dictionary(uniqueKeysWithValues: PetCatalog.pets.map { pet in
        let frames = (0..<pet.frameCount).map { frame -> NSImage? in
            assets.url(forResource: "\(pet.id)-\(frame)", withExtension: "png")
                .flatMap { NSImage(contentsOf: $0) }
        }
        return (pet.id, frames)
    })

    var body: some View {
        if let image = Self.images[pet.id]?[frame] {
            Image(nsImage: image)
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .accessibilityHidden(true)
        } else {
            Image(systemName: pet.symbol)
                .foregroundStyle(pet.color)
        }
    }
}
