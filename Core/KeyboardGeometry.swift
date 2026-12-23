import Foundation

/// Decides how wide the keyboard is and where it sits on the screen.
enum KeyboardGeometry {
    /// About the width of an iPhone Pro in portrait.
    static let defaultWidth: CGFloat = 402
    static let widthRange: ClosedRange<CGFloat> = 320...600
    static let widthStep: CGFloat = 10

    /// Short side of the screen, in points: about 466 closed and 669 open.
    static let openShortSide: CGFloat = 560

    /// Width alone can't tell open from closed: closed in landscape (~678) is
    /// nearly as wide as open in portrait (~669). The screen's short side can.
    static func isOpen(availableWidth: CGFloat, screen: CGSize) -> Bool {
        let short = min(screen.width, screen.height)
        let long = max(screen.width, screen.height)
        // Ignore a screen size that can't contain the keyboard (stale after folding).
        if short > 0, availableWidth <= long + 1 {
            return short >= openShortSide
        }
        return availableWidth >= openShortSide
    }

    static func clampedWidth(_ width: CGFloat) -> CGFloat {
        min(max(width, widthRange.lowerBound), widthRange.upperBound)
    }

    /// Horizontal placement of the keys: centered when open, full width when closed.
    static func span(availableWidth: CGFloat, isOpen: Bool, preferredWidth: CGFloat) -> (x: CGFloat, width: CGFloat) {
        guard isOpen else { return (0, availableWidth) }
        let width = min(clampedWidth(preferredWidth), availableWidth)
        return ((availableWidth - width) / 2, width)
    }

    /// Closed in landscape there is little height, so rows get shorter.
    static func rowHeight(availableWidth: CGFloat, isOpen: Bool) -> CGFloat {
        !isOpen && availableWidth >= openShortSide ? 42 : 54
    }
}
