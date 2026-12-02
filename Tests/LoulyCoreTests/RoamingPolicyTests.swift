import XCTest
@testable import LoulyCore

final class RoamingPolicyTests: XCTestCase {
    func testRunsOnlyForVisibleLouisWithRoamingEnabledAndMotionAllowed() {
        XCTAssertTrue(RoamingPolicy.shouldRun(isVisible: true, isLouis: true, isEnabled: true, reduceMotion: false))
    }

    func testDoesNotRunWhenPetIsHidden() {
        XCTAssertFalse(RoamingPolicy.shouldRun(isVisible: false, isLouis: true, isEnabled: true, reduceMotion: false))
    }

    func testDoesNotRunForAnotherMascot() {
        XCTAssertFalse(RoamingPolicy.shouldRun(isVisible: true, isLouis: false, isEnabled: true, reduceMotion: false))
    }

    func testDoesNotRunWhenRoamingIsDisabled() {
        XCTAssertFalse(RoamingPolicy.shouldRun(isVisible: true, isLouis: true, isEnabled: false, reduceMotion: false))
    }

    func testDoesNotRunWhenReduceMotionIsEnabled() {
        XCTAssertFalse(RoamingPolicy.shouldRun(isVisible: true, isLouis: true, isEnabled: true, reduceMotion: true))
    }

    func testPersistsPositionWhenInterruptedRoamHasDestination() {
        XCTAssertTrue(RoamingPolicy.shouldPersistPositionBeforeStopping(hasDestination: true, isRoaming: false))
    }

    func testPersistsPositionWhenRoamingStateIsActive() {
        XCTAssertTrue(RoamingPolicy.shouldPersistPositionBeforeStopping(hasDestination: false, isRoaming: true))
    }

    func testDoesNotPersistWhenNoRoamIsActive() {
        XCTAssertFalse(RoamingPolicy.shouldPersistPositionBeforeStopping(hasDestination: false, isRoaming: false))
    }
}
