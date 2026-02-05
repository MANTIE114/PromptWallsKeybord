
import UIKit

protocol KeyboardViewDelegate: AnyObject {
    func didTapKey(_ model: KeyModel)
    func didSelectCandidate(_ text: String)
}

class KeyboardView: UIView {
    
    weak var delegate: KeyboardViewDelegate?
    
    private let mainStackView = UIStackView()
    private var keyButtons: [KeyButton] = []
    
    // 候选词栏
    private let candidateBar = UIView()
    private let candidateScrollView = UIScrollView()
    private let candidateStackView = UIStackView()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        self.backgroundColor = UIColor(dynamicProvider: { $0.userInterfaceStyle == .dark ? UIColor(white: 0.1, alpha: 1.0) : UIColor(red: 209/255, green: 211/255, blue: 216/255, alpha: 1.0) })
        
        // 1. Candidate Bar Setup
        candidateBar.backgroundColor = UIColor(dynamicProvider: { $0.userInterfaceStyle == .dark ? UIColor(white: 0.15, alpha: 1.0) : UIColor(white: 0.95, alpha: 1.0) })
        candidateBar.translatesAutoresizingMaskIntoConstraints = false
        addSubview(candidateBar)
        
        candidateScrollView.showsHorizontalScrollIndicator = false
        candidateScrollView.translatesAutoresizingMaskIntoConstraints = false
        candidateBar.addSubview(candidateScrollView)
        
        candidateStackView.axis = .horizontal
        candidateStackView.spacing = 15
        candidateStackView.alignment = .center
        candidateStackView.translatesAutoresizingMaskIntoConstraints = false
        candidateScrollView.addSubview(candidateStackView)
        
        NSLayoutConstraint.activate([
            candidateBar.topAnchor.constraint(equalTo: self.topAnchor),
            candidateBar.leadingAnchor.constraint(equalTo: self.leadingAnchor),
            candidateBar.trailingAnchor.constraint(equalTo: self.trailingAnchor),
            candidateBar.heightAnchor.constraint(equalToConstant: 44),
            
            candidateScrollView.topAnchor.constraint(equalTo: candidateBar.topAnchor),
            candidateScrollView.bottomAnchor.constraint(equalTo: candidateBar.bottomAnchor),
            candidateScrollView.leadingAnchor.constraint(equalTo: candidateBar.leadingAnchor),
            candidateScrollView.trailingAnchor.constraint(equalTo: candidateBar.trailingAnchor),
            
            candidateStackView.leadingAnchor.constraint(equalTo: candidateScrollView.leadingAnchor, constant: 10),
            candidateStackView.trailingAnchor.constraint(equalTo: candidateScrollView.trailingAnchor, constant: -10),
            candidateStackView.centerYAnchor.constraint(equalTo: candidateScrollView.centerYAnchor),
            candidateStackView.heightAnchor.constraint(equalTo: candidateScrollView.heightAnchor)
        ])
        
        // 2. Keys StackView
        mainStackView.axis = .vertical
        mainStackView.distribution = .fillEqually
        mainStackView.spacing = 10 
        mainStackView.layoutMargins = UIEdgeInsets(top: 10, left: 3, bottom: 10, right: 3)
        mainStackView.isLayoutMarginsRelativeArrangement = true
        mainStackView.translatesAutoresizingMaskIntoConstraints = false
        
        addSubview(mainStackView)
        
        NSLayoutConstraint.activate([
            mainStackView.topAnchor.constraint(equalTo: candidateBar.bottomAnchor),
            mainStackView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
            mainStackView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
            mainStackView.bottomAnchor.constraint(equalTo: self.safeAreaLayoutGuide.bottomAnchor)
        ])
        
        // 默认加载英文键盘
        loadLayout(KeyboardLayout.letters)
    }
    
    func loadLayout(_ layout: [[KeyModel]]) {
        mainStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        keyButtons.removeAll()
        
        for rowModels in layout {
            let rowStack = UIStackView()
            rowStack.axis = .horizontal
            rowStack.spacing = 6
            rowStack.distribution = .fillProportionally // 使用 fillProportionally 
            
            for model in rowModels {
                let button = KeyButton(model: model)
                button.addTarget(self, action: #selector(keyTapped(_:)), for: .touchUpInside)
                keyButtons.append(button)
                rowStack.addArrangedSubview(button)
            }
            mainStackView.addArrangedSubview(rowStack)
        }
    }
    
    @objc private func keyTapped(_ sender: KeyButton) {
        guard let model = sender.keyModel else { return }
        delegate?.didTapKey(model)
    }
    
    // 切换布局
    func updateKeyboardType(_ type: KeyboardType) {
        switch type {
        case .alphabetic, .chinese:
            loadLayout(KeyboardLayout.letters)
        case .numeric:
            loadLayout(KeyboardLayout.numbers)
        case .symbolic:
            loadLayout(KeyboardLayout.numbers)
        }
    }
    
    // 更新候选词
    func updateCandidates(_ candidates: [String]) {
        // Clear old ones
        candidateStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        
        if candidates.isEmpty {
            return
        }
        
        for candidate in candidates {
            let btn = UIButton(type: .system)
            btn.setTitle(candidate, for: .normal)
            btn.setTitleColor(.label, for: .normal)
            btn.titleLabel?.font = .systemFont(ofSize: 18)
            btn.addTarget(self, action: #selector(candidateTapped(_:)), for: .touchUpInside)
            candidateStackView.addArrangedSubview(btn)
            
            // 添加分隔线
            if candidate != candidates.last {
                let sep = UIView()
                sep.backgroundColor = .lightGray
                sep.translatesAutoresizingMaskIntoConstraints = false
                sep.widthAnchor.constraint(equalToConstant: 1).isActive = true
                sep.heightAnchor.constraint(equalToConstant: 20).isActive = true
                candidateStackView.addArrangedSubview(sep)
            }
        }
    }
    
    @objc private func candidateTapped(_ sender: UIButton) {
        guard let text = sender.title(for: .normal) else { return }
        delegate?.didSelectCandidate(text)
    }
}
