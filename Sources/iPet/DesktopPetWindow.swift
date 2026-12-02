import AppKit
import Sparkle
import SwiftUI
import LoulyCore

@MainActor
final class PetAppDelegate: NSObject, NSApplicationDelegate {
    let preferences = PetPreferences()
    let playback = PetPlayback()
    let loginLaunch = LoginLaunchManager()
    private lazy var desktopWindow = DesktopPetWindow(preferences: preferences, playback: playback)
    private var updaterController: SPUStandardUpdaterController?
    private var welcomeWindow: NSWindow?

    private lazy var settingsWindow: NSWindow = {
        let window = NSWindow(contentViewController: NSHostingController(
            rootView: SettingsView(preferences: preferences, playback: playback, loginLaunch: loginLaunch, resetPosition: { [weak self] in
                self?.resetPosition()
            }, nudgePosition: { [weak self] dx, dy in
                self?.desktopWindow.nudge(dx: dx, dy: dy)
            })
        ))
        window.styleMask = [.titled, .closable]
        window.title = "Louly Ayarları"
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }()

    func showSettings() {
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow.makeKeyAndOrderFront(nil)
    }

    func showWelcome() {
        if let welcomeWindow {
            NSApp.activate(ignoringOtherApps: true)
            welcomeWindow.makeKeyAndOrderFront(nil)
            return
        }

        let window = NSWindow(contentViewController: NSHostingController(rootView: WelcomeView(
            openSettings: { [weak self] in
                self?.dismissWelcome(openSettings: true)
            },
            dismiss: { [weak self] in self?.dismissWelcome(openSettings: false) }
        )))
        window.styleMask = [.titled, .closable, .resizable]
        window.title = "Louly’ye Hoş Geldin"
        window.isReleasedWhenClosed = false
        window.center()
        window.setContentSize(NSSize(width: 380, height: 280))
        window.minSize = NSSize(width: 340, height: 220)
        window.delegate = self
        welcomeWindow = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func dismissWelcome(openSettings: Bool) {
        guard welcomeWindow != nil else { return }
        // Clear the delegate identity before closing so windowWillClose can't
        // process this dismissal a second time.
        let window = welcomeWindow
        welcomeWindow = nil
        preferences.hasSeenWelcome = true
        window?.close()
        if openSettings || preferences.showSettingsOnLaunch { showSettings() }
    }

    func checkForUpdates() {
        updaterController?.checkForUpdates(nil)
    }

    func reactToMenuCommand() {
        guard preferences.isPetVisible, preferences.clickAnimation else { return }
        desktopWindow.react()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
        preferences.visibilityChanged = { [weak self] in
            self?.updateVisibility()
        }
        preferences.windowOptionsChanged = { [weak self] in
            self?.desktopWindow.applyOptions()
        }
        preferences.spotifyOptionsChanged = { [weak self] in
            self?.desktopWindow.updateSpotifyMonitoring()
        }
        preferences.roamingOptionsChanged = { [weak self] in
            self?.desktopWindow.updateRoamTimer()
        }
        updateVisibility()
        if !preferences.hasSeenWelcome {
            showWelcome()
        } else if preferences.showSettingsOnLaunch {
            showSettings()
        }
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        if preferences.isPetVisible {
            desktopWindow.show()
        }
    }

    private func resetPosition() {
        preferences.windowOrigin = nil
        if preferences.isPetVisible { desktopWindow.show() }
    }

    private func updateVisibility() {
        if preferences.isPetVisible {
            desktopWindow.show()
        } else {
            desktopWindow.hide()
        }
    }
}

extension PetAppDelegate: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, window === welcomeWindow else { return }
        welcomeWindow = nil
        preferences.hasSeenWelcome = true
        if preferences.showSettingsOnLaunch { showSettings() }
    }
}

private final class DesktopPetWindow: NSPanel {
    private let preferences: PetPreferences
    private let playback: PetPlayback
    private var roamTimer: Timer?
    private var nextRoam = Date.now.addingTimeInterval(20)
    private var destination: CGPoint?
    private var pointerDown = false

    private func touch() {
        if RoamingPolicy.shouldPersistPositionBeforeStopping(
            hasDestination: destination != nil,
            isRoaming: playback.isRoaming
        ) {
            preferences.windowOrigin = frame.origin
        }
        playback.lastTouch = .now
        nextRoam = .now.addingTimeInterval(20)
        destination = nil
        playback.direction = 0
        playback.isRoaming = false
    }

    @objc private func roam() {
        let now = Date.now
        guard !pointerDown else { return }
        guard preferences.selectedPetID == "louis", preferences.louisRoams,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
              !playback.isSleeping(at: now, options: preferences),
              let bounds = screen?.visibleFrame else {
            playback.isRoaming = false
            if destination != nil {
                preferences.windowOrigin = frame.origin
                destination = nil
                playback.direction = 0
            }
            return
        }
        if destination == nil {
            guard now >= nextRoam else { return }
            let x = frame.minX + CGFloat.random(in: 85...170) * (Bool.random() ? 1 : -1)
            let y = frame.minY + CGFloat.random(in: -45...45)
            destination = CGPoint(
                x: min(max(x, bounds.minX), max(bounds.minX, bounds.maxX - frame.width)),
                y: min(max(y, bounds.minY), max(bounds.minY, bounds.maxY - frame.height))
            )
        }
        guard let destination else { return }
        let dx = destination.x - frame.minX
        let dy = destination.y - frame.minY
        let distance = hypot(dx, dy)
        if distance <= 6 {
            setFrameOrigin(destination)
            preferences.windowOrigin = frame.origin
            self.destination = nil
            playback.direction = 0
            playback.isRoaming = false
            nextRoam = now.addingTimeInterval(Double.random(in: 20...40))
        } else {
            if abs(dx) > 0.5 { playback.direction = dx > 0 ? 1 : -1 }
            else if playback.direction == 0 { playback.direction = 1 }
            let stepDistance = min(6, distance)
            playback.roamDistance += Double(stepDistance)
            playback.isRoaming = true
            setFrameOrigin(CGPoint(x: frame.minX + stepDistance * dx / distance,
                                   y: frame.minY + stepDistance * dy / distance))
        }
    }

    init(preferences: PetPreferences, playback: PetPlayback) {
        self.preferences = preferences
        self.playback = playback
        super.init(
            contentRect: CGRect(x: 0, y: 0, width: 112, height: 112),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        level = .floating
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(accessibilityDisplayOptionsDidChange(_:)),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
            object: nil
        )

        let host = DragHost(rootView: DesktopPetView(preferences: preferences, playback: playback))
        host.pressed = { [weak self] in
            self?.pointerDown = true
            self?.touch()
        }
        host.released = { [weak self] in
            self?.pointerDown = false
            self?.touch()
        }
        host.move = { [weak self] origin, pointer, deltaX in
            guard let self else { return }
            self.playback.lastTouch = .now
            if self.preferences.selectedPetID == "louis", self.preferences.louisRunsOnDrag {
                if deltaX != 0 { self.playback.direction = deltaX > 0 ? 1 : -1 }
                else if self.playback.direction == 0 { self.playback.direction = 1 }
            }
            self.move(to: origin, pointer: pointer)
        }
        host.finish = { [weak self] in
            guard let self else { return }
            self.preferences.windowOrigin = self.frame.origin
        }
        host.tap = { [weak self] in
            guard let self, self.preferences.clickAnimation else { return }
            self.playback.react()
        }
        contentView = host
    }

    func applyOptions() {
        alphaValue = preferences.opacity
        level = preferences.alwaysOnTop ? .floating : .normal
        ignoresMouseEvents = preferences.clickThrough
        collectionBehavior = preferences.allSpaces
            ? [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            : [.moveToActiveSpace, .ignoresCycle]

        let previousFrame = frame
        let dimension = preferences.size
        guard previousFrame.width != dimension else { return }
        setContentSize(CGSize(width: dimension, height: dimension))
        if isVisible {
            let center = CGPoint(x: previousFrame.midX, y: previousFrame.midY)
            move(to: CGPoint(x: center.x - dimension / 2, y: center.y - dimension / 2), pointer: center)
            preferences.windowOrigin = frame.origin
        }
    }

    func react() {
        guard preferences.clickAnimation else { return }
        touch()
        playback.react()
    }

    func nudge(dx: CGFloat, dy: CGFloat) {
        guard isVisible else { return }
        touch()
        let targetOrigin = CGPoint(x: frame.minX + dx, y: frame.minY + dy)
        move(to: targetOrigin, pointer: CGPoint(x: targetOrigin.x + frame.width / 2,
                                                y: targetOrigin.y + frame.height / 2))
        preferences.windowOrigin = frame.origin
    }

    func show() {
        applyOptions()
        guard let fallbackScreen = NSScreen.main else { return }
        let bounds = fallbackScreen.visibleFrame
        let origin = preferences.windowOrigin ?? CGPoint(
            x: bounds.maxX - frame.width - 20,
            y: bounds.minY + 20
        )
        move(to: origin, pointer: CGPoint(x: origin.x + frame.width / 2, y: origin.y + frame.height / 2))
        preferences.windowOrigin = frame.origin
        if !playback.visible { touch() }
        playback.visible = true
        updateRoamTimer()
        updateSpotifyMonitoring()
        orderFrontRegardless()
    }

    func hide() {
        stopRoamTimer()
        pointerDown = false
        touch()
        playback.visible = false
        updateSpotifyMonitoring()
        playback.reactionStart = nil
        orderOut(nil)
    }

    func updateRoamTimer() {
        let shouldRun = RoamingPolicy.shouldRun(
            isVisible: playback.visible,
            isLouis: preferences.selectedPetID == "louis",
            isEnabled: preferences.louisRoams,
            reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        )
        guard shouldRun else {
            stopRoamTimer()
            return
        }
        guard roamTimer == nil else { return }
        let timer = Timer(timeInterval: 1.0 / 18, target: self, selector: #selector(roam),
                          userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        roamTimer = timer
    }

    private func stopRoamTimer() {
        roamTimer?.invalidate()
        roamTimer = nil
        if RoamingPolicy.shouldPersistPositionBeforeStopping(
            hasDestination: destination != nil,
            isRoaming: playback.isRoaming
        ) {
            preferences.windowOrigin = frame.origin
        }
        destination = nil
        playback.direction = 0
        playback.isRoaming = false
    }

    @objc private func accessibilityDisplayOptionsDidChange(_ notification: Notification) {
        updateRoamTimer()
    }

    func updateSpotifyMonitoring() {
        playback.setSpotifyMonitoring(
            enabled: playback.visible
                && preferences.spotifyMusicMode
                && preferences.selectedPetID == "louis"
        )
    }

    private func move(to origin: CGPoint, pointer: CGPoint) {
        let target = CGRect(origin: origin, size: frame.size)
        let screen = NSScreen.screens.first { $0.frame.contains(pointer) }
            ?? NSScreen.screens.max {
                let first = $0.frame.intersection(target)
                let second = $1.frame.intersection(target)
                return (first.isNull ? 0 : first.width * first.height)
                    < (second.isNull ? 0 : second.width * second.height)
            }
        guard let bounds = screen?.visibleFrame else { return }
        setFrameOrigin(WindowPlacement.clampedOrigin(origin, windowSize: frame.size, to: bounds))
    }
}

private final class DragHost: NSHostingView<DesktopPetView> {
    var move: ((CGPoint, CGPoint, CGFloat) -> Void)?
    var pressed: (() -> Void)?
    var released: (() -> Void)?
    var finish: (() -> Void)?
    var tap: (() -> Void)?
    private var grabOffset: CGPoint?
    private var dragged = false

    override func hitTest(_ point: NSPoint) -> NSView? {
        frame.contains(point) ? self : nil
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        grabOffset = event.locationInWindow
        dragged = false
        pressed?()
    }

    override func mouseDragged(with event: NSEvent) {
        guard let grabOffset else { return }
        let pointer = NSEvent.mouseLocation
        dragged = true
        move?(CGPoint(x: pointer.x - grabOffset.x, y: pointer.y - grabOffset.y), pointer, event.deltaX)
    }

    override func mouseUp(with event: NSEvent) {
        guard grabOffset != nil else { return }
        released?()
        if dragged { finish?() } else { tap?() }
        grabOffset = nil
    }
}
