import Foundation

enum KeyAction: Hashable {
    case character(String)
    case shift, delete, space, enter, globe
    case page(KeyboardPage)
}

enum KeyboardPage: Hashable {
    case letters, numbers, symbols
}

struct Key: Equatable {
    let action: KeyAction
    /// Where the key is drawn.
    let frame: CGRect
    let row: Int
}

struct KeyboardLayout {
    static let stripHeight: CGFloat = 44
    static let bottomPadding: CGFloat = 4
    /// Taps this far outside the keys still count as the nearest edge key.
    static let edgeSlop: CGFloat = 24

    let keys: [Key]
    let bounds: CGRect
    let rowHeight: CGFloat

    static func height(rowHeight: CGFloat) -> CGFloat {
        stripHeight + rowHeight * 4 + bottomPadding
    }

    init(page: KeyboardPage, x: CGFloat, width: CGFloat, rowHeight: CGFloat, showsGlobe: Bool) {
        self.rowHeight = rowHeight
        bounds = CGRect(x: x, y: Self.stripHeight, width: width, height: rowHeight * 4)

        // Everything is measured in tenths of the width: one letter key is one unit.
        var rows: [(start: CGFloat, keys: [(KeyAction, CGFloat)])] = []
        func characters(_ text: String, _ units: CGFloat = 1) -> [(KeyAction, CGFloat)] {
            text.map { (.character(String($0)), units) }
        }

        switch page {
        case .letters:
            rows.append((0, characters("qwertyuiop")))
            rows.append((0.5, characters("asdfghjkl")))
            rows.append((0, [(.shift, 1.5)] + characters("zxcvbnm") + [(.delete, 1.5)]))
        case .numbers:
            rows.append((0, characters("1234567890")))
            rows.append((0, characters("-/:;()$&@\"")))
            rows.append((0, [(.page(.symbols), 1.5)] + characters(".,?!'", 1.4) + [(.delete, 1.5)]))
        case .symbols:
            rows.append((0, characters("[]{}#%^*+=")))
            rows.append((0, characters("_\\|~<>€£¥•")))
            rows.append((0, [(.page(.numbers), 1.5)] + characters(".,?!'", 1.4) + [(.delete, 1.5)]))
        }

        let pageKey = KeyAction.page(page == .letters ? .numbers : .letters)
        let left: [(KeyAction, CGFloat)] = showsGlobe ? [(pageKey, 1.25), (.globe, 1.25)] : [(pageKey, 2.5)]
        rows.append((0, left + [(.space, 5), (.enter, 2.5)]))

        let unit = width / 10
        let gapX = min(6, unit * 0.16)
        let gapY: CGFloat = rowHeight >= 50 ? 11 : 7
        var result: [Key] = []
        for (index, row) in rows.enumerated() {
            var cursor = x + row.start * unit
            let y = Self.stripHeight + CGFloat(index) * rowHeight
            for (action, units) in row.keys {
                var frame = CGRect(x: cursor, y: y, width: units * unit, height: rowHeight)
                    .insetBy(dx: gapX / 2, dy: gapY / 2)
                // Shift and delete sit slightly apart from the letters.
                if index == 2, units == 1.5 {
                    let extra = unit * 0.18
                    frame.size.width -= extra
                    if action == .delete { frame.origin.x += extra }
                }
                result.append(Key(action: action, frame: frame, row: index))
                cursor += units * unit
            }
        }
        keys = result
    }

    /// The key a touch belongs to. Gaps between keys go to the nearest key,
    /// and so do near misses just outside the left and right edges.
    func key(at point: CGPoint) -> Key? {
        guard point.x >= bounds.minX - Self.edgeSlop, point.x <= bounds.maxX + Self.edgeSlop,
              point.y >= bounds.minY - 6 else { return nil }
        let row = min(max(Int((point.y - bounds.minY) / rowHeight), 0), 3)
        func distance(_ key: Key) -> CGFloat {
            max(key.frame.minX - point.x, point.x - key.frame.maxX, 0)
        }
        return keys.filter { $0.row == row }.min { distance($0) < distance($1) }
    }
}
