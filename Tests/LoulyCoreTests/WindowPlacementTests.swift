import CoreGraphics
import XCTest
@testable import LoulyCore

final class WindowPlacementTests: XCTestCase {
    func testClampsStaleOriginIntoRemainingDisplayVisibleFrame() {
        let remainingDisplay = CGRect(x: 0, y: 0, width: 1440, height: 900)

        let clamped = WindowPlacement.clampedOrigin(
            CGPoint(x: 3000, y: 1500),
            windowSize: CGSize(width: 112, height: 112),
            to: remainingDisplay
        )

        XCTAssertEqual(clamped, CGPoint(x: 1328, y: 788))
    }

    func testPreservesOriginAlreadyInsideVisibleFrame() {
        let visibleFrame = CGRect(x: -1440, y: 0, width: 1440, height: 900)
        let origin = CGPoint(x: -1000, y: 240)

        XCTAssertEqual(
            WindowPlacement.clampedOrigin(origin, windowSize: CGSize(width: 112, height: 112), to: visibleFrame),
            origin
        )
    }
}
