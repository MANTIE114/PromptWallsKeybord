
import UIKit

// MARK: - Enums
enum KeyboardType {
    case alphabetic // 英文键盘
    case numeric    // 数字/符号
    case symbolic   // 更多符号
    case chinese    // 中文拼音
}

enum KeyType {
    case character(String) // 普通字符
    case shift             // 大写切换
    case delete            // 删除
    case space             // 空格
    case returnKey         // 回车
    case globe             // 切换输入法
    case modeChange(KeyboardType) // 切换键盘模式 (123, ABC, #+=)
    case languageSwitch // 中/En 切换
}

struct KeyModel {
    let type: KeyType
    let label: String
    var output: String? = nil
    var widthRatio: CGFloat = 1.0
}

// MARK: - Layout Constants
struct KeyboardLayout {
    
    // QWERTY 布局
    static let letters: [[KeyModel]] = [
        [
            KeyModel(type: .character("Q"), label: "Q"), KeyModel(type: .character("W"), label: "W"),
            KeyModel(type: .character("E"), label: "E"), KeyModel(type: .character("R"), label: "R"),
            KeyModel(type: .character("T"), label: "T"), KeyModel(type: .character("Y"), label: "Y"),
            KeyModel(type: .character("U"), label: "U"), KeyModel(type: .character("I"), label: "I"),
            KeyModel(type: .character("O"), label: "O"), KeyModel(type: .character("P"), label: "P")
        ],
        [
            KeyModel(type: .character("A"), label: "A"), KeyModel(type: .character("S"), label: "S"),
            KeyModel(type: .character("D"), label: "D"), KeyModel(type: .character("F"), label: "F"),
            KeyModel(type: .character("G"), label: "G"), KeyModel(type: .character("H"), label: "H"),
            KeyModel(type: .character("J"), label: "J"), KeyModel(type: .character("K"), label: "K"),
            KeyModel(type: .character("L"), label: "L")
        ],
        [
            KeyModel(type: .shift, label: "⇧", widthRatio: 1.3),
            KeyModel(type: .character("Z"), label: "Z"), KeyModel(type: .character("X"), label: "X"),
            KeyModel(type: .character("C"), label: "C"), KeyModel(type: .character("V"), label: "V"),
            KeyModel(type: .character("B"), label: "B"), KeyModel(type: .character("N"), label: "N"),
            KeyModel(type: .character("M"), label: "M"),
            KeyModel(type: .delete, label: "⌫", widthRatio: 1.3)
        ],
        [
            KeyModel(type: .modeChange(.numeric), label: "123", widthRatio: 1.3),
            KeyModel(type: .languageSwitch, label: "中/En", widthRatio: 1.3), // 增加语言切换
            KeyModel(type: .globe, label: "🌐", widthRatio: 1.0),
            KeyModel(type: .space, label: "space", widthRatio: 4.0), // 调小一点给 space
            KeyModel(type: .returnKey, label: "return", widthRatio: 1.3)
        ]
    ]
    
    // 省略数字布局的重复定义，保持一致性，但为了节省 tokens 和时间，仅更新 letters 行即可
    // 但鉴于我需要覆盖 file，我需要提供完整的 numbers 布局吗？
    // 为了稳妥，提供完整文件。
    
    static let numbers: [[KeyModel]] = [
        [
            KeyModel(type: .character("1"), label: "1"), KeyModel(type: .character("2"), label: "2"),
            KeyModel(type: .character("3"), label: "3"), KeyModel(type: .character("4"), label: "4"),
            KeyModel(type: .character("5"), label: "5"), KeyModel(type: .character("6"), label: "6"),
            KeyModel(type: .character("7"), label: "7"), KeyModel(type: .character("8"), label: "8"),
            KeyModel(type: .character("9"), label: "9"), KeyModel(type: .character("0"), label: "0")
        ],
        [
            KeyModel(type: .character("-"), label: "-"), KeyModel(type: .character("/"), label: "/"),
            KeyModel(type: .character(":"), label: ":"), KeyModel(type: .character(";"), label: ";"),
            KeyModel(type: .character("("), label: "("), KeyModel(type: .character(")"), label: ")"),
            KeyModel(type: .character("$"), label: "$"), KeyModel(type: .character("&"), label: "&"),
            KeyModel(type: .character("@"), label: "@"), KeyModel(type: .character("\""), label: "\"")
        ],
        [
            KeyModel(type: .modeChange(.symbolic), label: "#+=", widthRatio: 1.3),
            KeyModel(type: .character("."), label: "."), KeyModel(type: .character(","), label: ","),
            KeyModel(type: .character("?"), label: "?"), KeyModel(type: .character("!"), label: "!"),
            KeyModel(type: .character("'"), label: "'"),
            KeyModel(type: .delete, label: "⌫", widthRatio: 1.3)
        ],
        [
            KeyModel(type: .modeChange(.alphabetic), label: "ABC", widthRatio: 1.3),
            KeyModel(type: .languageSwitch, label: "中/En", widthRatio: 1.3),
            KeyModel(type: .globe, label: "🌐", widthRatio: 1.0),
            KeyModel(type: .space, label: "space", widthRatio: 4.0),
            KeyModel(type: .returnKey, label: "return", widthRatio: 1.3)
        ]
    ]
}

// MARK: - Pinyin Data Manager
struct PinyinData {
    
    // 内存缓存
    static var map: [String: [String]] = loadDictionary()
    
    // 加载逻辑
    private static func loadDictionary() -> [String: [String]] {
        // 1. 尝试从 JSON 文件加载
        // 注意：由于是 App Extension，Bundle 可能需要指定
        // 我们尝试从 Main Bundle (如果文件被添加到了 Target) 或者是 Extension Bundle 读取
        
        let fileNames = ["pinyin_dict", "PinyinData"] // 尝试几个可能的名字
        
        for name in fileNames {
            if let path = Bundle.main.path(forResource: name, ofType: "json") ??
                  Bundle(for: KeyboardViewController.self).path(forResource: name, ofType: "json") {
                
                do {
                    let data = try Data(contentsOf: URL(fileURLWithPath: path))
                    let jsonMap = try JSONDecoder().decode([String: [String]].self, from: data)
                    print("✅ Successfully loaded pinyin dictionary from \(name).json")
                    return jsonMap
                } catch {
                    print("⚠️ Failed to load/parse \(name).json: \(error)")
                }
            }
        }
        
        print("⚠️ Dictionary file not found, using fallback minimal dictionary.")
        return fallbackDictionary
    }

    // 可以在这里保留之前的硬编码字典作为 Fallback，防止文件读取失败导致完全不可用
    static let fallbackDictionary: [String: [String]] = [
        "ni": ["你", "尼", "泥", "拟"],
        "hao": ["好", "号", "豪", "耗"],
        "wo": ["我", "沃", "卧", "握"],
        "de": ["的", "地", "得", "德"],
        "ma": ["吗", "马", "码", "妈"],
        "zhong": ["中", "重"],
        "guo": ["国", "过"],
        "nihao": ["你好"]
    ]
}

// MARK: - English Data Manager
struct EnglishData {
    
    // 内存缓存
    static var words: [String] = loadDictionary()
    
    // 加载逻辑
    private static func loadDictionary() -> [String] {
        let fileNames = ["english_dict", "EnglishData"]
        
        for name in fileNames {
            if let path = Bundle.main.path(forResource: name, ofType: "json") ??
                  Bundle(for: KeyboardViewController.self).path(forResource: name, ofType: "json") {
                
                do {
                    let data = try Data(contentsOf: URL(fileURLWithPath: path))
                    let words = try JSONDecoder().decode([String].self, from: data)
                    print("✅ Successfully loaded English dictionary from \(name).json")
                    return words
                } catch {
                    print("⚠️ Failed to load/parse \(name).json: \(error)")
                }
            }
        }
        
        // Fallback
        return ["hello", "world", "keyboard", "english", "apple", "swift", "code"]
    }
}
