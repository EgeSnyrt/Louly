import CoreGraphics

public enum WindowPlacement {
    public static func clampedOrigin(_ origin: CGPoint, windowSize: CGSize, to visibleFrame: CGRect) -> CGPoint {
        CGPoint(
            x: min(max(origin.x, visibleFrame.minX), max(visibleFrame.minX, visibleFrame.maxX - windowSize.width)),
            y: min(max(origin.y, visibleFrame.minY), max(visibleFrame.minY, visibleFrame.maxY - windowSize.height))
        )
    }
}

public enum RoamingPolicy {
    public static func shouldRun(isVisible: Bool, isLouis: Bool, isEnabled: Bool, reduceMotion: Bool) -> Bool {
        isVisible && isLouis && isEnabled && !reduceMotion
    }

    public static func shouldPersistPositionBeforeStopping(hasDestination: Bool, isRoaming: Bool) -> Bool {
        hasDestination || isRoaming
    }
}
