import UIKit

/// The − / + strip shown above the keys after holding the 123 key.
final class WidthBar: UIStackView {
    var onChange: ((CGFloat) -> Void)?
    var onReset: (() -> Void)?
    var onDone: (() -> Void)?

    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        axis = .horizontal
        distribution = .fillEqually
        spacing = 6
        label.textAlignment = .center
        label.numberOfLines = 2
        label.font = UIFont.systemFont(ofSize: 11)
        label.textColor = .label
        addArrangedSubview(button("−") { [weak self] in self?.onChange?(-KeyboardGeometry.widthStep) })
        addArrangedSubview(label)
        addArrangedSubview(button("+") { [weak self] in self?.onChange?(KeyboardGeometry.widthStep) })
        addArrangedSubview(button("Reset") { [weak self] in self?.onReset?() })
        addArrangedSubview(button("Done") { [weak self] in self?.onDone?() })
    }

    required init(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// The second line shows what the phone reports, to help if the wrong layout appears.
    func show(width: CGFloat, isOpen: Bool, available: CGFloat, screen: CGSize) {
        label.text = "\(Int(width)) \(isOpen ? "open" : "closed")\n\(Int(available)) · \(Int(screen.width))×\(Int(screen.height))"
    }

    private func button(_ title: String, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: title.count == 1 ? 26 : 16)
        button.backgroundColor = KeyCap.letterColor
        button.layer.cornerRadius = 8
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return button
    }
}
