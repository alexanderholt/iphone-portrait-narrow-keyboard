import UIKit

/// How one key looks. Touches are handled by KeyboardView.
final class KeyCap: UIView {
    enum Style { case letter, function, prominent }

    private let label = UILabel()
    private let icon = UIImageView()
    private var style = Style.letter

    var shownText: String? { label.text }
    var isPressed = false { didSet { updateColors() } }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        layer.cornerRadius = 8
        layer.cornerCurve = .continuous
        layer.shadowOpacity = 0.25
        layer.shadowRadius = 0
        layer.shadowOffset = CGSize(width: 0, height: 1)
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        icon.contentMode = .center
        addSubview(label)
        addSubview(icon)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds.insetBy(dx: 2, dy: 0)
        icon.frame = bounds
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 8).cgPath
    }

    func show(text: String?, symbol: String?, fontSize: CGFloat, style: Style) {
        self.style = style
        label.text = text
        label.font = UIFont.systemFont(ofSize: fontSize)
        let configuration = UIImage.SymbolConfiguration(pointSize: 18, weight: .regular)
        icon.image = symbol.flatMap { UIImage(systemName: $0, withConfiguration: configuration) }
        updateColors()
    }

    private func updateColors() {
        let foreground: UIColor = style == .prominent ? .white : .label
        label.textColor = foreground
        icon.tintColor = foreground
        switch style {
        case .letter: backgroundColor = isPressed ? Self.functionColor : Self.letterColor
        case .function: backgroundColor = isPressed ? Self.letterColor : Self.functionColor
        case .prominent: backgroundColor = isPressed ? Self.functionColor : .systemBlue
        }
    }

    static let letterColor = UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(white: 0.42, alpha: 1) : .white
    }
    static let functionColor = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(white: 0.28, alpha: 1)
            : UIColor(red: 0.67, green: 0.69, blue: 0.73, alpha: 1)
    }
}
