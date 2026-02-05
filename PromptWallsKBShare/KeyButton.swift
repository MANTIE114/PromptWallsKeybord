
import UIKit

class KeyButton: UIButton {
    
    var keyModel: KeyModel?
    
    // 颜色配置
    private let regularKeyColor = UIColor(dynamicProvider: { $0.userInterfaceStyle == .dark ? UIColor(white: 0.4, alpha: 1.0) : UIColor.white })
    private let highlightedKeyColor = UIColor(dynamicProvider: { $0.userInterfaceStyle == .dark ? UIColor(white: 0.2, alpha: 1.0) : UIColor(white: 0.8, alpha: 1.0) })
    private let specialKeyColor = UIColor(dynamicProvider: { $0.userInterfaceStyle == .dark ? UIColor(white: 0.25, alpha: 1.0) : UIColor(red: 172/255, green: 174/255, blue: 184/255, alpha: 1.0) })
    
    // 阴影
    private let shadowColor = UIColor.black.cgColor
    
    init(model: KeyModel) {
        self.keyModel = model
        super.init(frame: .zero)
        setupStyle()
        configure(with: model)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupStyle() {
        self.layer.cornerRadius = 5.0
        self.layer.shadowOffset = CGSize(width: 0, height: 1)
        self.layer.shadowOpacity = 0.35
        self.layer.shadowRadius = 0
        self.layer.shadowColor = shadowColor
        self.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .regular)
        self.setTitleColor(UIColor.label, for: .normal)
        self.translatesAutoresizingMaskIntoConstraints = false
                
        // 添加按下事件的反馈
        self.addTarget(self, action: #selector(touchDown), for: [.touchDown, .touchDragEnter])
        self.addTarget(self, action: #selector(touchUp), for: [.touchUpInside, .touchDragExit, .touchCancel])
        
        // 降低内容压缩阻力，允许按钮缩小
        self.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        self.setContentHuggingPriority(.defaultLow, for: .horizontal)
    }
    
    func configure(with model: KeyModel) {
        self.keyModel = model
        
        switch model.type {
        case .character(let char):
            self.setTitle(char, for: .normal)
            self.backgroundColor = regularKeyColor
            
        case .shift:
            self.setTitle(model.label, for: .normal)
            self.backgroundColor = specialKeyColor
            
        case .delete:
            self.setTitle(model.label, for: .normal)
            self.backgroundColor = specialKeyColor
            
        case .modeChange, .globe, .returnKey, .languageSwitch:
            self.setTitle(model.label, for: .normal)
            self.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .medium)
            self.backgroundColor = specialKeyColor
            
        case .space:
            self.setTitle(model.label, for: .normal)
            self.backgroundColor = regularKeyColor
            
        default:
            self.setTitle(model.label, for: .normal)
            self.backgroundColor = regularKeyColor
        }
    }
    
    @objc private func touchDown() {
        switch keyModel?.type {
        case .character, .space:
            self.backgroundColor = self.highlightedKeyColor
        default:
            self.backgroundColor = UIColor.white
        }
    }
    
    @objc private func touchUp() {
        configure(with: self.keyModel!) // 重新应用默认颜色
    }
}

// 扩展 KeyButton 以支持 proportional layout
extension KeyButton {
    override var intrinsicContentSize: CGSize {
        // 使用较小的基数 (例如 10)，避免总宽度过大导致 StackView 无法正确压缩
        // 主要是通过比例来控制相对宽度，并不依赖具体的点数值
        return CGSize(width: (keyModel?.widthRatio ?? 1.0) * 20, height: 44)
    }
}
