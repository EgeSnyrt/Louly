import AppKit
import CoreServices
import Observation
import SwiftUI
import LoulyCore

private struct SpotifyPlaybackCheck {
    let id: UUID
    let sessionID: UUID
    let task: Task<SpotifyPlaybackStatus, Never>
}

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
    private(set) var spotifyStatus: SpotifyPlaybackStatus = .inactive
    private(set) var reactionVariant = 0
    @ObservationIgnored private var spotifyMonitorTask: Task<Void, Never>?
    @ObservationIgnored private var spotifySessionID: UUID?
    @ObservationIgnored private var spotifyCheck: SpotifyPlaybackCheck?
    @ObservationIgnored private let spotifyReader = SpotifyPlaybackReader()

    func setSpotifyMonitoring(enabled: Bool) {
        guard enabled else {
            spotifySessionID = nil
            spotifyMonitorTask?.cancel()
            spotifyMonitorTask = nil
            spotifyCheck?.task.cancel()
            spotifyCheck = nil
            spotifyIsPlaying = false
            spotifyStatus = .inactive
            return
        }
        guard spotifyMonitorTask == nil else { return }
        let sessionID = UUID()
        spotifySessionID = sessionID
        spotifyMonitorTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.spotifySessionID == sessionID else { return }
                let spotifyIsRunning = NSWorkspace.shared.runningApplications.contains {
                    $0.bundleIdentifier == "com.spotify.client"
                }
                await self.refreshSpotifyStatus(sessionID: sessionID, isRunning: spotifyIsRunning)
                guard self.spotifySessionID == sessionID else { return }
                do {
                    try await Task.sleep(for: .seconds(3))
                } catch {
                    return
                }
            }
        }
    }

    func retrySpotifyCheck() {
        guard let sessionID = spotifySessionID else { return }
        Task { await refreshSpotifyStatus(sessionID: sessionID) }
    }

    private func refreshSpotifyStatus(sessionID: UUID, isRunning: Bool? = nil) async {
        guard spotifySessionID == sessionID else { return }
        if let spotifyCheck, spotifyCheck.sessionID == sessionID {
            _ = await spotifyCheck.task.value
            return
        }

        let spotifyIsRunning = isRunning ?? NSWorkspace.shared.runningApplications.contains {
            $0.bundleIdentifier == "com.spotify.client"
        }
        guard spotifyIsRunning else {
            guard spotifySessionID == sessionID else { return }
            applySpotifyStatus(.notRunning)
            return
        }

        spotifyStatus = .checking
        let checkTask = Task { await spotifyReader.playbackStatus() }
        let checkID = UUID()
        spotifyCheck = SpotifyPlaybackCheck(id: checkID, sessionID: sessionID, task: checkTask)
        let status = await checkTask.value
        guard spotifySessionID == sessionID else {
            if spotifyCheck?.id == checkID { spotifyCheck = nil }
            return
        }
        guard spotifyCheck?.id == checkID else { return }
        spotifyCheck = nil
        applySpotifyStatus(status)
    }

    private func applySpotifyStatus(_ status: SpotifyPlaybackStatus) {
        spotifyStatus = status
        spotifyIsPlaying = status == .playing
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
    private static let requestTimeout: TimeInterval = 2
    private var currentOperation: (id: UUID, task: Task<SpotifyPlaybackStatus, Never>)?

    func playbackStatus() async -> SpotifyPlaybackStatus {
        if let currentOperation {
            return await currentOperation.task.value
        }

        let operationID = UUID()
        let task = Task.detached(priority: .utility) { () -> SpotifyPlaybackStatus in
            guard let event = Self.playerStateEvent() else {
                return .error
            }
            let result: NSAppleEventDescriptor
            do {
                result = try event.sendEvent(options: .defaultOptions, timeout: Self.requestTimeout)
            } catch {
                let number = (error as NSError).code
                return SpotifyPlaybackStatus.classify(errorNumber: number, playerState: nil)
            }
            return SpotifyPlaybackStatus.classify(
                errorNumber: nil,
                playerState: result.stringValue,
                hasResult: result.descriptorType != typeNull
            )
        }
        currentOperation = (id: operationID, task: task)
        let status = await task.value
        if currentOperation?.id == operationID {
            currentOperation = nil
        }
        return status
    }

    private static func playerStateEvent() -> NSAppleEventDescriptor? {
        let target = NSAppleEventDescriptor(bundleIdentifier: "com.spotify.client")
        let event = NSAppleEventDescriptor(
            eventClass: kAECoreSuite,
            eventID: kAEGetData,
            targetDescriptor: target,
            returnID: AEReturnID(kAutoGenerateReturnID),
            transactionID: AETransactionID(kAnyTransactionID)
        )

        let objectSpecifier = NSAppleEventDescriptor.record()
        guard let nullContainer = NSAppleEventDescriptor(
            descriptorType: DescType(typeNull), bytes: nil, length: 0
        ) else {
            return nil
        }
        objectSpecifier.setDescriptor(
            NSAppleEventDescriptor(typeCode: OSType(cApplication)),
            forKeyword: AEKeyword(keyAEDesiredClass)
        )
        objectSpecifier.setDescriptor(
            nullContainer,
            forKeyword: AEKeyword(keyAEContainer)
        )
        objectSpecifier.setDescriptor(
            NSAppleEventDescriptor(enumCode: OSType(formPropertyID)),
            forKeyword: AEKeyword(keyAEKeyForm)
        )
        objectSpecifier.setDescriptor(
            NSAppleEventDescriptor(typeCode: OSType(0x70506C53)), // Spotify's `pPlS` player state property.
            forKeyword: AEKeyword(keyAEKeyData)
        )

        guard let propertySpecifier = NSAppleEventDescriptor(
            descriptorType: typeObjectSpecifier,
            data: objectSpecifier.data
        ) else {
            return nil
        }
        event.setParam(propertySpecifier, forKeyword: keyDirectObject)
        // Get Data expects a list of descriptor types, ordered by preference.
        let requestedTypes = NSAppleEventDescriptor.list()
        requestedTypes.insert(NSAppleEventDescriptor(typeCode: typeUnicodeText), at: 1)
        event.setParam(requestedTypes, forKeyword: keyAERequestedType)
        return event
    }
}

struct PetSprite: View {
    let pet: Pet
    let frame: Int

    private static let assets = Bundle.module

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
