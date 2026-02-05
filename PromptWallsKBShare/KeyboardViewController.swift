
import UIKit

class KeyboardViewController: UIInputViewController {
    
    private var keyboardView: KeyboardView!
    
    // State
    private var isCapsLocked = false
    private var isShifted = false
    private var inputMode: KeyboardType = .alphabetic // 当前输入模式
    
    // Pinyin State
    private var pinyinBuffer: String = "" // 当前输入的拼音 (e.g. "ni")
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupKeyboardView()
    }
    
    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
    }
    
    // MARK: - Setup
    private func setupKeyboardView() {
        self.view.subviews.forEach { $0.removeFromSuperview() }
        
        keyboardView = KeyboardView(frame: .zero)
        keyboardView.delegate = self
        keyboardView.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(keyboardView)
        
        NSLayoutConstraint.activate([
            keyboardView.topAnchor.constraint(equalTo: self.view.topAnchor),
            keyboardView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
            keyboardView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
            keyboardView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
            keyboardView.heightAnchor.constraint(greaterThanOrEqualToConstant: 260)
        ])
    }
    
    // MARK: - Pinyin Logic
    private func handlePinyinInput(char: String) {
        pinyinBuffer.append(char)
        updateCandidates()
    }
    
    private func updateCandidates() {
        if pinyinBuffer.isEmpty {
            keyboardView.updateCandidates([])
            return
        }
        
        var results: [String] = []
        let lowerBuffer = pinyinBuffer.lowercased()
        
        // 1. 精确匹配 (Exact match)
        if let exactMatches = PinyinData.map[lowerBuffer] {
            results.append(contentsOf: exactMatches)
        }
        
        // 2. 前缀匹配 (Prefix match) - 查找以当前输入开头的词组
        // 注意：这种遍历在数据量大时性能较差，但对于 Demo 字典是可以的
        if lowerBuffer.count >= 2 { // 至少输入2个字母才开始联想词组
             let prefixMatches = PinyinData.map.filter { key, _ in
                 return key.hasPrefix(lowerBuffer) && key != lowerBuffer // 排除已完全匹配的
             }.flatMap { $0.value }
            
             // 简单的去重并添加到结果
             for match in prefixMatches {
                 if !results.contains(match) {
                     results.append(match)
                 }
             }
        }
        
        // 3. Fallback: Show raw pinyin
        // 如果结果太少，或者是空的，把拼音自己放进去方便用户直接上屏字母
        if results.isEmpty || results.count < 3 {
             if !results.contains(pinyinBuffer) {
                 results.append(pinyinBuffer)
             }
        }
        
        keyboardView.updateCandidates(results)
    }
    
    private func commitText(_ text: String) {
        self.textDocumentProxy.insertText(text)
        // 提交后清除拼音 buffer
        pinyinBuffer = ""
        keyboardView.updateCandidates([])
        
        // 如果是中文模式，提交完一个字后，通常还是保持在中文模式
    }
}

// MARK: - Delegate
extension KeyboardViewController: KeyboardViewDelegate {
    
    func didSelectCandidate(_ text: String) {
        commitText(text)
    }
    
    func didTapKey(_ model: KeyModel) {
        // Feedback
        let feedbackGenerator = UIImpactFeedbackGenerator(style: .light)
        feedbackGenerator.prepare()
        feedbackGenerator.impactOccurred()
        
        switch model.type {
        case .character(let char):
            if inputMode == .chinese {
                // 如果是中文模式，且输入是字母
                if char.rangeOfCharacter(from: CharacterSet.letters) != nil {
                    handlePinyinInput(char: char.lowercased())
                } else {
                    // 符号直接上屏
                    if !pinyinBuffer.isEmpty {
                        // 如果有拼音没上屏，先把拼音 raw 上屏 (或者第一个候选)
                        commitText(pinyinBuffer)
                    }
                    self.textDocumentProxy.insertText(char)
                }
            } else {
                // 英文模式
                var textToInsert = char
                if !isShifted && !isCapsLocked {
                    textToInsert = char.lowercased()
                }
                self.textDocumentProxy.insertText(textToInsert)
                
                if isShifted && !isCapsLocked {
                    isShifted = false
                    // TODO: Update UI
                }
            }
            
        case .space:
            if !pinyinBuffer.isEmpty {
                // 拼音模式下空格：上屏第一个候选
                if let first = PinyinData.map[pinyinBuffer.lowercased()]?.first {
                    commitText(first)
                } else {
                    commitText(pinyinBuffer)
                }
            } else {
                self.textDocumentProxy.insertText(" ")
            }
            
        case .returnKey:
            if !pinyinBuffer.isEmpty {
                commitText(pinyinBuffer) // 回车直接上屏英文
            }
            self.textDocumentProxy.insertText("\n")
            
        case .delete:
            if !pinyinBuffer.isEmpty {
                pinyinBuffer.removeLast()
                updateCandidates()
            } else {
                self.textDocumentProxy.deleteBackward()
            }
            
        case .shift:
            isShifted.toggle()
            
        case .modeChange(let newMode):
            // 切换到符号/数字时，清除拼音 buffer
            if !pinyinBuffer.isEmpty {
                commitText(pinyinBuffer)
            }
            // 保持 inputMode 逻辑，如果是数字键盘，只是临时切换 layout，inputMode 变量本身可能不需要变？
            // 这里我们把 layout 切换和 mode 切换分开。
            keyboardView.updateKeyboardType(newMode)
            
        case .languageSwitch:
            // 切换 中/En
            if inputMode == .chinese {
                inputMode = .alphabetic
                pinyinBuffer = ""
                keyboardView.updateCandidates([])
                // 提示用户 (可选：在 candidate bar 显示 Current: English)
                 keyboardView.updateCandidates(["Current: English"])
            } else {
                inputMode = .chinese
                keyboardView.updateCandidates(["当前: 中文模式"])
            }
            
        case .globe:
            self.advanceToNextInputMode()
            
        default:
            break
        }
    }
}
