import XCTest
@testable import Core

final class GeometryTests: XCTestCase {
    let inner = CGSize(width: 669, height: 951), outer = CGSize(width: 466, height: 678)

    func testOpenAndClosedInBothOrientations() {
        XCTAssertTrue(KeyboardGeometry.isOpen(availableWidth: 669, screen: inner))
        XCTAssertTrue(KeyboardGeometry.isOpen(availableWidth: 951, screen: inner))
        XCTAssertFalse(KeyboardGeometry.isOpen(availableWidth: 466, screen: outer))
        XCTAssertFalse(KeyboardGeometry.isOpen(availableWidth: 678, screen: outer))
        // Smaller estimate of the inner size.
        XCTAssertTrue(KeyboardGeometry.isOpen(availableWidth: 626, screen: CGSize(width: 626, height: 890)))
    }

    func testStaleOrMissingScreenFallsBackToWidth() {
        XCTAssertTrue(KeyboardGeometry.isOpen(availableWidth: 951, screen: outer))
        XCTAssertTrue(KeyboardGeometry.isOpen(availableWidth: 669, screen: .zero))
        XCTAssertFalse(KeyboardGeometry.isOpen(availableWidth: 466, screen: .zero))
    }

    func testCenteredWhenOpenFullWhenClosed() {
        for available: CGFloat in [669, 951] {
            let span = KeyboardGeometry.span(availableWidth: available, isOpen: true, preferredWidth: 402)
            XCTAssertEqual(span.width, 402)
            XCTAssertEqual(span.x, available - span.x - span.width, accuracy: 0.01)
        }
        for available: CGFloat in [466, 678] {
            let span = KeyboardGeometry.span(availableWidth: available, isOpen: false, preferredWidth: 402)
            XCTAssertEqual(span.x, 0)
            XCTAssertEqual(span.width, available)
        }
    }

    func testWidthIsClamped() {
        XCTAssertEqual(KeyboardGeometry.span(availableWidth: 669, isOpen: true, preferredWidth: 5).width, 320)
        XCTAssertEqual(KeyboardGeometry.span(availableWidth: 669, isOpen: true, preferredWidth: 5000).width, 600)
    }
}

final class LayoutTests: XCTestCase {
    func layout(_ page: KeyboardPage = .letters, globe: Bool = false) -> KeyboardLayout {
        KeyboardLayout(page: page, x: 133.5, width: 402, rowHeight: 54, showsGlobe: globe)
    }

    func testKeysStayInsideAndNeverOverlap() {
        for page in [KeyboardPage.letters, .numbers, .symbols] {
            for globe in [true, false] {
                let layout = layout(page, globe: globe)
                for (i, a) in layout.keys.enumerated() {
                    XCTAssertTrue(a.frame.minX >= layout.bounds.minX && a.frame.maxX <= layout.bounds.maxX + 0.01
                        && a.frame.minY >= layout.bounds.minY && a.frame.maxY <= layout.bounds.maxY + 0.01, "\(a)")
                    for b in layout.keys[(i + 1)...] { XCTAssertFalse(a.frame.intersects(b.frame), "\(a) \(b)") }
                }
            }
        }
    }

    func testTappingEachKeyCenterHitsIt() {
        for page in [KeyboardPage.letters, .numbers, .symbols] {
            let layout = layout(page, globe: true)
            for key in layout.keys {
                XCTAssertEqual(layout.key(at: CGPoint(x: key.frame.midX, y: key.frame.midY)), key)
            }
        }
    }

    func testEdgeTapsAndBlankSides() {
        let layout = layout()
        XCTAssertEqual(layout.key(at: CGPoint(x: 133.5 - 20, y: 70))?.action, .character("q"))
        XCTAssertEqual(layout.key(at: CGPoint(x: 133.5 - 20, y: 125))?.action, .character("a"))
        XCTAssertEqual(layout.key(at: CGPoint(x: 535.5 + 20, y: 70))?.action, .character("p"))
        XCTAssertEqual(layout.key(at: CGPoint(x: 535.5 + 20, y: 125))?.action, .character("l"))
        XCTAssertNil(layout.key(at: CGPoint(x: 60, y: 125)))
        XCTAssertNil(layout.key(at: CGPoint(x: 620, y: 125)))
        XCTAssertNil(layout.key(at: CGPoint(x: 300, y: 10)))
    }
}

final class TypingTests: XCTestCase {
    func testSentenceCapitals() {
        let cases: [(String?, Bool)] = [
            (nil, true), ("", true), ("Hi", false), ("Hi ", false), ("Hi.", false), ("Hi. ", true),
            ("Really?  ", true), ("Hi\n", true), ("Hi\n ", true), ("He said \"no.\" ", true), ("one, ", false),
        ]
        for (text, expected) in cases {
            XCTAssertEqual(TypingRules.shouldCapitalize(after: text, mode: .sentences), expected, text ?? "nil")
        }
        XCTAssertTrue(TypingRules.shouldCapitalize(after: "john ", mode: .words))
        XCTAssertFalse(TypingRules.shouldCapitalize(after: "", mode: .none))
        XCTAssertTrue(TypingRules.shouldCapitalize(after: "AB", mode: .all))
    }

    func testDoubleSpace() {
        XCTAssertTrue(TypingRules.shouldInsertPeriod(before: "word ", sinceLastSpace: 0.2))
        XCTAssertFalse(TypingRules.shouldInsertPeriod(before: "word ", sinceLastSpace: 2))
        XCTAssertFalse(TypingRules.shouldInsertPeriod(before: "word. ", sinceLastSpace: 0.2))
        XCTAssertFalse(TypingRules.shouldInsertPeriod(before: "word  ", sinceLastSpace: 0.2))
        XCTAssertFalse(TypingRules.shouldInsertPeriod(before: " ", sinceLastSpace: 0.2))
    }

    func testShift() {
        XCTAssertEqual(TypingRules.shiftAfterTap(.off, sinceLastTap: 5), .on)
        XCTAssertEqual(TypingRules.shiftAfterTap(.on, sinceLastTap: 5), .off)
        XCTAssertEqual(TypingRules.shiftAfterTap(.on, sinceLastTap: 0.1), .locked)
        XCTAssertEqual(TypingRules.shiftAfterTap(.off, sinceLastTap: 0.1), .locked)
        XCTAssertEqual(TypingRules.shiftAfterTap(.locked, sinceLastTap: 0.1), .off)
    }

    func testWordDelete() {
        XCTAssertEqual(TypingRules.previousWordLength(in: "hello world"), 5)
        XCTAssertEqual(TypingRules.previousWordLength(in: "hello world  "), 7)
        XCTAssertEqual(TypingRules.previousWordLength(in: nil), 1)
        XCTAssertEqual(TypingRules.previousWordLength(in: "\n"), 1)
    }
}
