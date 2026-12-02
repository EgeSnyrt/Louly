import Observation
import ServiceManagement
import LoulyCore

@MainActor
@Observable
final class LoginLaunchManager {
    private(set) var status: LoginLaunchStatus
    private(set) var failureMessage: String?

    init() {
        status = Self.map(SMAppService.mainApp.status)
    }

    func refresh() {
        status = Self.map(SMAppService.mainApp.status)
    }

    func setEnabled(_ enabled: Bool) {
        failureMessage = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            refresh()
            if enabled && status == .notRegistered {
                failureMessage = LoginLaunchStatus.registrationFailureMessage
            }
        } catch {
            refresh()
            if status != .requiresApproval {
                failureMessage = LoginLaunchStatus.registrationFailureMessage
            }
        }
    }

    func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    private static func map(_ status: SMAppService.Status) -> LoginLaunchStatus {
        switch status {
        case .notRegistered: .notRegistered
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notFound: .unavailable
        @unknown default: .unavailable
        }
    }
}
