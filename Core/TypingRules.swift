import Foundation

enum ShiftState: Equatable {
    case off, on, locked
}

enum Capitalization {
    case none, words, sentences, all
}

enum TypingRules {
    static let doubleSpaceInterval: TimeInterval = 0.7
    static let doubleTapInterval: TimeInterval = 0.3

    /// Whether the next letter should be a capital, given the text before the cursor.
    static func shouldCapitalize(after text: String?, mode: Capitalization) -> Bool {
        switch mode {
        case .none: return false
        case .all: return true
        case .words, .sentences: break
        }
        guard let text, let last = text.last else { return true }
        guard last.isWhitespace else { return false }
        if mode == .words || last.isNewline { return true }

        var rest = Substring(text)
        while let character = rest.last, character.isWhitespace {
            if character.isNewline { return true }
            rest.removeLast()
        }
        while let character = rest.last, "\"'”’)]".contains(character) { rest.removeLast() }
        guard let end = rest.last else { return true }
        return ".!?".contains(end)
    }

    /// Whether a second space should turn "word " into "word. ".
    static func shouldInsertPeriod(before text: String?, sinceLastSpace: TimeInterval) -> Bool {
        guard sinceLastSpace <= doubleSpaceInterval, let text, text.last == " " else { return false }
        guard let previous = text.dropLast().last else { return false }
        return previous.isLetter || previous.isNumber || "\"'”’)]".contains(previous)
    }

    static func shiftAfterTap(_ state: ShiftState, sinceLastTap: TimeInterval) -> ShiftState {
        if state == .locked { return .off }
        if sinceLastTap <= doubleTapInterval { return .locked }
        return state == .on ? .off : .on
    }

    /// How many characters to delete to remove the previous word.
    static func previousWordLength(in text: String?) -> Int {
        guard let text, !text.isEmpty else { return 1 }
        var rest = Substring(text)
        while rest.last?.isWhitespace == true { rest.removeLast() }
        while let character = rest.last, !character.isWhitespace { rest.removeLast() }
        return max(text.count - rest.count, 1)
    }
}
