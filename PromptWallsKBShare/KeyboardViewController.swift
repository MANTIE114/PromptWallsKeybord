
import UIKit

class KeyboardViewController: UIInputViewController {
    
    private var keyboardView: KeyboardView!
    
    // State
    private var isCapsLocked = false
    private var isShifted = false
    private var inputMode: KeyboardType = .alphabetic // 当前输入模式
    
    // Pinyin State
    private var pinyinBuffer: String = "" // 当前输入的拼音 (e.g. "ni")
    
    // English State
    private var englishBuffer: String = "" // 当前正在输入的英文单词
    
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
        
        // 2. 前缀匹配 (Prefix match)
        if lowerBuffer.count >= 2 {
             let prefixMatches = PinyinData.map.filter { key, _ in
                 return key.hasPrefix(lowerBuffer) && key != lowerBuffer 
             }.flatMap { $0.value }
            
             for match in prefixMatches {
                 if !results.contains(match) {
                     results.append(match)
                 }
             }
        }
        
        // 3. Fallback
        if results.isEmpty || results.count < 3 {
             if !results.contains(pinyinBuffer) {
                 results.append(pinyinBuffer)
             }
        }
        
        keyboardView.updateCandidates(results)
    }
    
    // MARK: - English Logic
    private func handleEnglishInput(char: String) {
        // 如果输入的是非字母（比如空格标点会在 didTapKey 处理），这里只处理字母追加
        englishBuffer.append(char)
        updateEnglishCandidates()
    }
    
    private func updateEnglishCandidates() {
        if englishBuffer.isEmpty {
            keyboardView.updateCandidates([])
            return
        }
        
        // 简单的 Trie 或 Filter 查找
        let lowerBuffer = englishBuffer.lowercased()
        // 性能注意：EnglishData.words 可能很大，生产环境应使用 Trie 树做前缀搜索
        // 这里只是 Filter 演示
        var matches = EnglishData.words.filter { word in
            return word.lowercased().hasPrefix(lowerBuffer) && word.lowercased() != lowerBuffer
        }
        
        // 限制数量
        if matches.count > 20 {
            matches = Array(matches.prefix(20))
        }
        
        // 将原始输入也作为候选，可能是新词
        // 还可以加上首字母大写的版本（如果是句首）
        
        // 排序优化：越短的越靠前
        matches.sort { $0.count < $1.count }
        
        // 如果完全匹配，不要把自己作为候选？或者放在第一位？
        // 策略：候选栏只显示补全建议。
        
        keyboardView.updateCandidates(matches)
    }
    
    private func commitText(_ text: String) {
        // 如果是英文补全，通常是替换当前输入的 buffer
        if inputMode == .alphabetic && !englishBuffer.isEmpty {
            // 删除已输入的 buffer 长度
            for _ in 0..<englishBuffer.count {
                self.textDocumentProxy.deleteBackward()
            }
            self.textDocumentProxy.insertText(text + " ") // 英文补全后通常加空格
            englishBuffer = ""
            keyboardView.updateCandidates([])
        } else {
            // 中文或普通插入
            self.textDocumentProxy.insertText(text)
            // 提交后清除拼音 buffer
            pinyinBuffer = ""
            keyboardView.updateCandidates([])
        }
        
        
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
                // ... (中文逻辑保持不变)
                if char.rangeOfCharacter(from: CharacterSet.letters) != nil {
                    handlePinyinInput(char: char.lowercased())
                } else {
                    if !pinyinBuffer.isEmpty {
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
                
                // 英文联想逻辑
                if char.rangeOfCharacter(from: CharacterSet.letters) != nil {
                     handleEnglishInput(char: textToInsert)
                } else {
                     // 输入了非字母（比如数字或某些符号），打断当前单词
                     englishBuffer = ""
                     keyboardView.updateCandidates([])
                }
                
                if isShifted && !isCapsLocked {
                    isShifted = false
                    // TODO: Update UI
                }
            }
            
        case .space:
            if !pinyinBuffer.isEmpty {
                // 中文模式下空格：上屏第一个候选
                if let first = PinyinData.map[pinyinBuffer.lowercased()]?.first {
                    commitText(first)
                } else {
                    commitText(pinyinBuffer)
                }
            } else {
                self.textDocumentProxy.insertText(" ")
                // 英文模式下空格：视为单词结束
                englishBuffer = ""
                keyboardView.updateCandidates([])
            }
            
        case .returnKey:
            if !pinyinBuffer.isEmpty {
                commitText(pinyinBuffer) 
            }
            self.textDocumentProxy.insertText("\n")
            // 英文模式下回车：视为单词结束
            englishBuffer = ""
            keyboardView.updateCandidates([])
            
        case .delete:
            if !pinyinBuffer.isEmpty {
                pinyinBuffer.removeLast()
                updateCandidates()
            } else if !englishBuffer.isEmpty && inputMode == .alphabetic {
                // 英文模式删除
                englishBuffer.removeLast()
                self.textDocumentProxy.deleteBackward()
                updateEnglishCandidates()
            } else {
                self.textDocumentProxy.deleteBackward()
                // 确保 buffer 空
                if inputMode == .alphabetic {
                    englishBuffer = "" 
                    keyboardView.updateCandidates([])
                }
            }
            
        case .shift:
            isShifted.toggle()
            
        case .modeChange(let newMode):
            // 切换到符号/数字时，清除拼音 buffer
            if !pinyinBuffer.isEmpty {
                commitText(pinyinBuffer)
            }
            // 清除英文 buffer
            englishBuffer = ""
            keyboardView.updateCandidates([])
            
            keyboardView.updateKeyboardType(newMode)
            
        case .languageSwitch:
            // 切换 中/En
            if inputMode == .chinese {
                inputMode = .alphabetic
                pinyinBuffer = ""
                keyboardView.updateCandidates([])
                 // 提示 (可选)
            } else {
                inputMode = .chinese
                englishBuffer = "" // 清除英文状态
                keyboardView.updateCandidates(["当前: 中文模式"])
            }
            
        case .globe:
            self.advanceToNextInputMode()
            
        default:
            break
        }
    }
}
