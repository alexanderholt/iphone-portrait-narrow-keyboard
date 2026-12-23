import UIKit

@MainActor
protocol KeyboardViewDelegate: AnyObject {
    func keyPressed(_ action: KeyAction)
    func moveCursor(by offset: Int)
    func deleteRepeated(count: Int)
    func showWidthControls()
}

/// Draws the keys and turns touches into key presses.
final class KeyboardView: UIView {
    weak var delegate: KeyboardViewDelegate?

    private(set) var layout: KeyboardLayout?
    private var caps: [KeyAction: KeyCap] = [:]
    private let popup = KeyCap()

    /// Touches that are down and haven't typed their key yet.
    private var pending: [(touch: UITouch, key: Key)] = []
    private var holdTimer: Timer?
    private var cursorTouch: UITouch?
    private var cursorX: CGFloat = 0
    private var deleteCount = 0

    private let holdDelay: TimeInterval = 0.4
    private let pointsPerCharacter: CGFloat = 9

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        // Fully transparent areas of a keyboard extension don't receive touches.
        backgroundColor = UIColor(white: 0.5, alpha: 0.01)
        popup.isHidden = true
        popup.layer.zPosition = 1
        addSubview(popup)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    // MARK: Appearance

    func update(layout: KeyboardLayout, shift: ShiftState, returnTitle: String?, returnIsProminent: Bool) {
        self.layout = layout
        let actions = Set(layout.keys.map(\.action))
        for (action, cap) in caps where !actions.contains(action) {
            cap.removeFromSuperview()
            caps[action] = nil
        }
        for key in layout.keys {
            let cap = caps[key.action] ?? {
                let cap = KeyCap()
                caps[key.action] = cap
                insertSubview(cap, belowSubview: popup)
                return cap
            }()
            cap.frame = key.frame
            configure(cap, for: key.action, shift: shift, returnTitle: returnTitle, returnIsProminent: returnIsProminent)
        }
    }

    func frame(of action: KeyAction) -> CGRect? {
        layout?.keys.first { $0.action == action }?.frame
    }

    private func configure(_ cap: KeyCap, for action: KeyAction, shift: ShiftState, returnTitle: String?, returnIsProminent: Bool) {
        switch action {
        case .character(let text):
            let shown = shift == .off ? text : text.uppercased()
            cap.show(text: shown, symbol: nil, fontSize: 24, style: .letter)
        case .shift:
            let symbol = shift == .off ? "shift" : (shift == .on ? "shift.fill" : "capslock.fill")
            cap.show(text: nil, symbol: symbol, fontSize: 16, style: shift == .off ? .function : .letter)
        case .delete:
            cap.show(text: nil, symbol: "delete.left", fontSize: 16, style: .function)
        case .space:
            cap.show(text: "space", symbol: nil, fontSize: 16, style: .letter)
        case .globe:
            cap.show(text: nil, symbol: "globe", fontSize: 16, style: .function)
        case .enter:
            cap.show(text: returnTitle, symbol: returnTitle == nil ? "return" : nil, fontSize: 16,
                     style: returnIsProminent ? .prominent : .function)
        case .page(let page):
            let title = page == .letters ? "ABC" : (page == .numbers ? "123" : "#+=")
            cap.show(text: title, symbol: nil, fontSize: 16, style: .function)
        }
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard cursorTouch == nil, let key = layout?.key(at: touch.location(in: self)) else { continue }
            // Fast typing: a new finger down finishes the key still held by the last one.
            commitPending()
            UIDevice.current.playInputClick()
            switch key.action {
            case .shift, .delete:
                // These act immediately. They stay pending only for highlighting and repeat.
                pending.append((touch, key))
                delegate?.keyPressed(key.action)
            default:
                pending.append((touch, key))
            }
            highlight()
            startHoldTimer(for: key, touch: touch)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let point = touch.location(in: self)
            if touch === cursorTouch {
                let steps = Int((point.x - cursorX) / pointsPerCharacter)
                if steps != 0 {
                    delegate?.moveCursor(by: steps)
                    cursorX += CGFloat(steps) * pointsPerCharacter
                }
                continue
            }
            // Sliding from one character to another before lifting picks the new one.
            guard let index = pending.firstIndex(where: { $0.touch === touch }),
                  case .character = pending[index].key.action,
                  let key = layout?.key(at: point), key != pending[index].key,
                  case .character = key.action else { continue }
            pending[index].key = key
            highlight()
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            if touch === cursorTouch {
                cursorTouch = nil
                highlight()
                continue
            }
            guard let index = pending.firstIndex(where: { $0.touch === touch }) else { continue }
            commit(pending.remove(at: index).key)
        }
        if pending.isEmpty { stopHoldTimer() }
        highlight()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        pending.removeAll { entry in touches.contains(entry.touch) }
        if let touch = cursorTouch, touches.contains(touch) { cursorTouch = nil }
        if pending.isEmpty { stopHoldTimer() }
        highlight()
    }

    func cancelTouches() {
        pending.removeAll()
        cursorTouch = nil
        stopHoldTimer()
        highlight()
    }

    private func commitPending() {
        stopHoldTimer()
        let entries = pending
        pending.removeAll()
        for entry in entries { commit(entry.key) }
    }

    private func commit(_ key: Key) {
        switch key.action {
        case .shift, .delete: break // Already done on touch down.
        default: delegate?.keyPressed(key.action)
        }
    }

    // MARK: Holding a key

    private func startHoldTimer(for key: Key, touch: UITouch) {
        stopHoldTimer()
        switch key.action {
        case .delete, .space, .page: break
        default: return
        }
        holdTimer = Timer.scheduledTimer(withTimeInterval: holdDelay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.held(key, touch: touch) }
        }
    }

    private func stopHoldTimer() {
        holdTimer?.invalidate()
        holdTimer = nil
        deleteCount = 0
    }

    private func held(_ key: Key, touch: UITouch) {
        guard pending.contains(where: { $0.touch === touch }) else { return }
        switch key.action {
        case .delete:
            holdTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.deleteCount += 1
                    self.delegate?.deleteRepeated(count: self.deleteCount)
                }
            }
        case .space:
            pending.removeAll { $0.touch === touch }
            cursorTouch = touch
            cursorX = touch.location(in: self).x
            highlight()
        case .page:
            pending.removeAll { $0.touch === touch }
            highlight()
            delegate?.showWidthControls()
        default:
            break
        }
    }

    // MARK: Highlighting

    private func highlight() {
        let active = Set(pending.map(\.key.action))
        for (action, cap) in caps {
            cap.isPressed = active.contains(action)
            cap.alpha = cursorTouch == nil ? 1 : 0.5
        }
        guard let key = pending.last?.key, case .character(let text) = key.action, let cap = caps[key.action] else {
            popup.isHidden = true
            return
        }
        let height = min(key.frame.height + 6, key.frame.minY)
        popup.frame = CGRect(x: key.frame.minX - 8, y: key.frame.minY - height,
                             width: key.frame.width + 16, height: height)
        popup.show(text: cap.shownText ?? text, symbol: nil, fontSize: 32, style: .letter)
        popup.isHidden = false
    }
}
