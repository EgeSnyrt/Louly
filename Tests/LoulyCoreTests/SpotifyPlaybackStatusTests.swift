import XCTest
@testable import LoulyCore

final class SpotifyPlaybackStatusTests: XCTestCase {
    func testPermissionDeniedAppleEvent() {
        XCTAssertEqual(.classify(errorNumber: -1743, playerState: nil), .permissionDenied)
    }

    func testOtherAppleEventError() {
        XCTAssertEqual(.classify(errorNumber: -600, playerState: nil), .error)
    }

    func testPlaying() {
        XCTAssertEqual(.classify(errorNumber: nil, playerState: "playing"), .playing)
    }

    func testPausedAndStoppedAreNotPlaying() {
        XCTAssertEqual(.classify(errorNumber: nil, playerState: "paused"), .notPlaying)
        XCTAssertEqual(.classify(errorNumber: nil, playerState: "stopped"), .notPlaying)
    }

    func testMissingOrMalformedResultIsError() {
        XCTAssertEqual(.classify(errorNumber: nil, playerState: nil), .error)
        XCTAssertEqual(.classify(errorNumber: nil, playerState: "unexpected"), .error)
        XCTAssertEqual(.classify(errorNumber: nil, playerState: "playing", hasResult: false), .error)
    }
}
