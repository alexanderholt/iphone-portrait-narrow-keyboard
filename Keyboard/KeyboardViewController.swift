import UIKit

final class KeyboardViewController: UIInputViewController {
    private let keyboardView = KeyboardView()
    private let widthBar = WidthBar()
    private let globeButton = UIButton(type: .custom)
    private var heightConstraint: NSLayoutConstraint?

    private var page = KeyboardPage.letters
    private var shift = ShiftState.off
    private var lastShiftTap = Date.distantPast
    private var lastSpace = Date.distantPast

    private static let widthKey = "keyboardWidth"
    private var preferredWidth: CGFloat {
        get {
            let saved = UserDefaults.standard.double(forKey: Self.widthKey)
            return saved > 0 ? CGFloat(saved) : KeyboardGeometry.defaultWidth
        }
        set { UserDefaults.standard.set(Double(KeyboardGeometry.clampedWidth(newValue)), forKey: Self.widthKey) }
    }

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        inputView?.allowsSelfSizing = true
        keyboardView.delegate = self
        view.addSubview(keyboardView)

        // A real button, so holding it shows the system's list of keyboards.
        globeButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        globeButton.backgroundColor = UIColor(white: 0.5, alpha: 0.01)
        view.addSubview(globeButton)

        widthBar.isHidden = true
        widthBar.onChange = { [weak self] change in
            guard let self else { return }
            self.preferredWidth += change
            self.refresh()
        }
        widthBar.onReset = { [weak self] in
            self?.preferredWidth = KeyboardGeometry.defaultWidth
            self?.refresh()
        }
        widthBar.onDone = { [weak self] in self?.widthBar.isHidden = true }
        view.addSubview(widthBar)

        let constraint = view.heightAnchor.constraint(equalToConstant: KeyboardLayout.height(rowHeight: 54))
        constraint.priority = UILayoutPriority(999)
        constraint.isActive = true
        heightConstraint = constraint
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        page = startingPage
        updateAutoShift()
        refresh()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        keyboardView.cancelTouches()
        widthBar.isHidden = true
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        refresh()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        // This can arrive late. Don't undo a shift the user just tapped.
        if Date().timeIntervalSince(lastShiftTap) > 0.5 { updateAutoShift() }
        refresh()
    }

    // MARK: Layout

    private var screenSize: CGSize {
        (view.window?.windowScene?.screen ?? UIScreen.main).bounds.size
    }

    private func refresh() {
        let available = view.bounds.width
        guard available > 0 else { return }
        let screen = screenSize
        let isOpen = KeyboardGeometry.isOpen(availableWidth: available, screen: screen)
        let span = KeyboardGeometry.span(availableWidth: available, isOpen: isOpen, preferredWidth: preferredWidth)
        let rowHeight = KeyboardGeometry.rowHeight(availableWidth: available, isOpen: isOpen)
        let height = KeyboardLayout.height(rowHeight: rowHeight)
        if heightConstraint?.constant != height { heightConstraint?.constant = height }

        overrideUserInterfaceStyle = textDocumentProxy.keyboardAppearance == .dark ? .dark : .unspecified

        let layout = KeyboardLayout(page: page, x: span.x, width: span.width, rowHeight: rowHeight,
                                    showsGlobe: needsInputModeSwitchKey)
        keyboardView.frame = CGRect(x: 0, y: 0, width: available, height: height)
        let title = returnTitle
        keyboardView.update(layout: layout, shift: shift, returnTitle: title, returnIsProminent: title != nil)

        if let frame = keyboardView.frame(of: .globe) {
            globeButton.frame = frame
            globeButton.isHidden = false
        } else {
            globeButton.isHidden = true
        }
        widthBar.frame = CGRect(x: span.x + 3, y: 4, width: span.width - 6, height: KeyboardLayout.stripHeight - 8)
        widthBar.show(width: span.width, isOpen: isOpen, available: available, screen: screen)
    }

    private var returnTitle: String? {
        switch textDocumentProxy.returnKeyType ?? .default {
        case .go: return "go"
        case .search, .google, .yahoo: return "search"
        case .send: return "send"
        case .done: return "done"
        case .next: return "next"
        case .join: return "join"
        case .continue: return "continue"
        default: return nil
        }
    }

    private var startingPage: KeyboardPage {
        switch textDocumentProxy.keyboardType ?? .default {
        case .numberPad, .decimalPad, .phonePad, .numbersAndPunctuation, .asciiCapableNumberPad: return .numbers
        default: return .letters
        }
    }

    // MARK: Typing

    private var capitalization: Capitalization {
        switch textDocumentProxy.autocapitalizationType ?? .sentences {
        case .none: return .none
        case .words: return .words
        case .allCharacters: return .all
        default: return .sentences
        }
    }

    private func updateAutoShift() {
        guard shift != .locked else { return }
        let before = textDocumentProxy.documentContextBeforeInput
        shift = TypingRules.shouldCapitalize(after: before, mode: capitalization) ? .on : .off
    }

    private func insertSpace() {
        let before = textDocumentProxy.documentContextBeforeInput
        if TypingRules.shouldInsertPeriod(before: before, sinceLastSpace: Date().timeIntervalSince(lastSpace)) {
            textDocumentProxy.deleteBackward()
            textDocumentProxy.insertText(". ")
            lastSpace = .distantPast
        } else {
            textDocumentProxy.insertText(" ")
            lastSpace = Date()
        }
        page = .letters
    }
}

extension KeyboardViewController: KeyboardViewDelegate {
    func keyPressed(_ action: KeyAction) {
        switch action {
        case .character(let text):
            textDocumentProxy.insertText(page == .letters && shift != .off ? text.uppercased() : text)
            // Like Apple's keyboard, an apostrophe returns to the letters.
            if text == "'" { page = .letters }
            updateAutoShift()
        case .space:
            insertSpace()
            updateAutoShift()
        case .enter:
            textDocumentProxy.insertText("\n")
            page = startingPage
            updateAutoShift()
        case .delete:
            textDocumentProxy.deleteBackward()
            updateAutoShift()
        case .shift:
            shift = TypingRules.shiftAfterTap(shift, sinceLastTap: Date().timeIntervalSince(lastShiftTap))
            lastShiftTap = Date()
        case .page(let newPage):
            page = newPage
        case .globe:
            break // Handled by globeButton.
        }
        refresh()
    }

    func moveCursor(by offset: Int) {
        textDocumentProxy.adjustTextPosition(byCharacterOffset: offset)
    }

    func deleteRepeated(count: Int) {
        // After about two seconds, delete whole words.
        if count > 20 {
            guard count % 3 == 0 else { return }
            let length = TypingRules.previousWordLength(in: textDocumentProxy.documentContextBeforeInput)
            for _ in 0..<length { textDocumentProxy.deleteBackward() }
        } else {
            textDocumentProxy.deleteBackward()
        }
        updateAutoShift()
        refresh()
    }

    func showWidthControls() {
        widthBar.isHidden = false
        refresh()
    }
}

/// Needed for key click sounds.
extension UIInputView: @retroactive UIInputViewAudioFeedback {
    public var enableInputClicksWhenVisible: Bool { true }
}
