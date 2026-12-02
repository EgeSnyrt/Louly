import Testing
@testable import LoulyCore

struct LoginLaunchStatusTests {
    @Test func onlyEnabledStatusReportsLoginLaunchEnabled() {
        #expect(LoginLaunchStatus.enabled.isEnabled)
        #expect(!LoginLaunchStatus.notRegistered.isEnabled)
        #expect(!LoginLaunchStatus.requiresApproval.isEnabled)
        #expect(!LoginLaunchStatus.unavailable.isEnabled)
    }

    @Test func approvalAndUnavailableStatusesExplainNextStepInTurkish() {
        #expect(LoginLaunchStatus.requiresApproval.message.contains("onay"))
        #expect(LoginLaunchStatus.unavailable.message.contains("Uygulamalar"))
        #expect(LoginLaunchStatus.registrationFailureMessage.contains("Giriş Öğeleri"))
    }
}
