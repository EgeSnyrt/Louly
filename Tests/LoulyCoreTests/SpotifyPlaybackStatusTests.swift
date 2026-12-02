import XCTest
@testable import LoulyCore

final class SpotifyPlaybackStatusTests: XCTestCase {
    func testPermissionDeniedAppleEvent() {
        XCTAssertEqual(SpotifyPlaybackStatus.classify(errorNumber: -1743, playerState: nil), .permissionDenied)
    }

    func testOtherAppleEventError() {
        XCTAssertEqual(SpotifyPlaybackStatus.classify(errorNumber: -600, playerState: nil), .error)
    }

    func testAppleEventTimeoutIsRetryableError() {
        XCTAssertEqual(SpotifyPlaybackStatus.classify(errorNumber: -1712, playerState: nil), .error)
        XCTAssertTrue(SpotifyPlaybackStatus.classify(errorNumber: -1712, playerState: nil).canRetry)
    }

    func testPlaying() {
        XCTAssertEqual(SpotifyPlaybackStatus.classify(errorNumber: nil, playerState: "playing"), .playing)
    }

    func testPausedAndStoppedAreNotPlaying() {
        XCTAssertEqual(SpotifyPlaybackStatus.classify(errorNumber: nil, playerState: "paused"), .notPlaying)
        XCTAssertEqual(SpotifyPlaybackStatus.classify(errorNumber: nil, playerState: "stopped"), .notPlaying)
    }

    func testMissingOrMalformedResultIsError() {
        XCTAssertEqual(SpotifyPlaybackStatus.classify(errorNumber: nil, playerState: nil), .error)
        XCTAssertEqual(SpotifyPlaybackStatus.classify(errorNumber: nil, playerState: "unexpected"), .error)
        XCTAssertEqual(SpotifyPlaybackStatus.classify(errorNumber: nil, playerState: "playing", hasResult: false), .error)
    }
}
