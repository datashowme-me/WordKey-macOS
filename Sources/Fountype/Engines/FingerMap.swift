import SwiftUI

enum FingerType: String {
    case pinky, ring, middle, index, thumb

    var displayName: String {
        switch self {
        case .pinky: return "小指"
        case .ring: return "无名指"
        case .middle: return "中指"
        case .index: return "食指"
        case .thumb: return "拇指"
        }
    }

    var color: Color {
        switch self {
        case .pinky: return Color(red: 0.88, green: 0.11, blue: 0.28)   // #e11d48
        case .ring: return Color(red: 0.85, green: 0.47, blue: 0.02)    // #d97706
        case .middle: return Color(red: 0.02, green: 0.59, blue: 0.41)  // #059669
        case .index: return Color(red: 0.15, green: 0.39, blue: 0.92)   // #2563eb
        case .thumb: return Color(red: 0.49, green: 0.23, blue: 0.93)   // #7c3aed
        }
    }
}

enum HandSide: String {
    case left, right, both

    var prefix: String {
        switch self {
        case .left: return "左手"
        case .right: return "右手"
        case .both: return ""
        }
    }
}

struct FingerInfo: Equatable {
    let id: String
    let hand: HandSide
    let finger: FingerType
    let label: String
    let color: Color

    init(hand: HandSide, finger: FingerType) {
        self.id = "\(hand.rawValue)-\(finger.rawValue)"
        self.hand = hand
        self.finger = finger
        self.label = hand.prefix + finger.displayName
        self.color = finger.color
    }
}

enum FingerMotion {
    case tap, up, down, left, right
}

struct KeyGuidance {
    let key: String
    let finger: FingerInfo
    let homeKey: String
    let motion: FingerMotion
    let moveHint: String
}

struct KeyDefinition: Identifiable {
    let id: String
    let key: String
    let display: String
    let isHomeKey: Bool
    let widthMultiplier: CGFloat

    init(_ key: String, display: String? = nil, isHomeKey: Bool = false, widthMultiplier: CGFloat = 1.0) {
        self.id = key
        self.key = key
        self.display = display ?? key.uppercased()
        self.isHomeKey = isHomeKey
        self.widthMultiplier = widthMultiplier
    }
}

enum FingerMap {
    static let leftPinky = FingerInfo(hand: .left, finger: .pinky)
    static let leftRing = FingerInfo(hand: .left, finger: .ring)
    static let leftMiddle = FingerInfo(hand: .left, finger: .middle)
    static let leftIndex = FingerInfo(hand: .left, finger: .index)
    static let rightIndex = FingerInfo(hand: .right, finger: .index)
    static let rightMiddle = FingerInfo(hand: .right, finger: .middle)
    static let rightRing = FingerInfo(hand: .right, finger: .ring)
    static let rightPinky = FingerInfo(hand: .right, finger: .pinky)
    static let thumb = FingerInfo(hand: .both, finger: .thumb)

    static let keyFingerMap: [String: FingerInfo] = [
        "`": leftPinky, "1": leftPinky, "q": leftPinky, "a": leftPinky, "z": leftPinky,
        "2": leftRing, "w": leftRing, "s": leftRing, "x": leftRing,
        "3": leftMiddle, "e": leftMiddle, "d": leftMiddle, "c": leftMiddle,
        "4": leftIndex, "5": leftIndex, "r": leftIndex, "t": leftIndex, "f": leftIndex, "g": leftIndex, "v": leftIndex, "b": leftIndex,
        "6": rightIndex, "7": rightIndex, "y": rightIndex, "u": rightIndex, "h": rightIndex, "j": rightIndex, "n": rightIndex, "m": rightIndex,
        "8": rightMiddle, "i": rightMiddle, "k": rightMiddle, ",": rightMiddle,
        "9": rightRing, "o": rightRing, "l": rightRing, ".": rightRing,
        "0": rightPinky, "-": rightPinky, "=": rightPinky, "p": rightPinky, "[": rightPinky, "]": rightPinky,
        ";": rightPinky, "'": rightPinky, "\\": rightPinky, "/": rightPinky,
        " ": thumb,
    ]

    static let fingerHomeKey: [String: String] = [
        "left-pinky": "a",
        "left-ring": "s",
        "left-middle": "d",
        "left-index": "f",
        "right-index": "j",
        "right-middle": "k",
        "right-ring": "l",
        "right-pinky": ";",
        "both-thumb": " ",
    ]

    private static let topRowKeys: Set<String> = [
        "q", "w", "e", "r", "t", "y", "u", "i", "o", "p",
        "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-"
    ]

    private static let bottomRowKeys: Set<String> = [
        "z", "x", "c", "v", "b", "n", "m", ",", ".", "/"
    ]

    static let keyboardRows: [[KeyDefinition]] = [
        [
            KeyDefinition("q"), KeyDefinition("w"), KeyDefinition("e"), KeyDefinition("r"), KeyDefinition("t"),
            KeyDefinition("y"), KeyDefinition("u"), KeyDefinition("i"), KeyDefinition("o"), KeyDefinition("p"),
        ],
        [
            KeyDefinition("a"), KeyDefinition("s"), KeyDefinition("d"), KeyDefinition("f", isHomeKey: true), KeyDefinition("g"),
            KeyDefinition("h"), KeyDefinition("j", isHomeKey: true), KeyDefinition("k"), KeyDefinition("l"), KeyDefinition(";"), KeyDefinition("'"),
        ],
        [
            KeyDefinition("z"), KeyDefinition("x"), KeyDefinition("c"), KeyDefinition("v"), KeyDefinition("b"),
            KeyDefinition("n"), KeyDefinition("m"), KeyDefinition(","), KeyDefinition("."), KeyDefinition("-"),
        ],
        [
            KeyDefinition(" ", display: "SPACE · 空格", widthMultiplier: 5.4)
        ]
    ]

    static func fingerInfo(for key: String) -> FingerInfo? {
        keyFingerMap[key.lowercased()]
    }

    static func guidance(for key: String) -> KeyGuidance? {
        let k = key.lowercased()
        guard let finger = fingerInfo(for: k) else { return nil }
        let homeKey = fingerHomeKey[finger.id] ?? k
        let displayKey = k == " " ? "空格" : k.uppercased()
        let displayHome = homeKey == " " ? "空格" : homeKey.uppercased()

        if k == " " {
            return KeyGuidance(key: k, finger: finger, homeKey: homeKey, motion: .tap, moveHint: "大拇指轻敲空格")
        }
        if k == homeKey {
            return KeyGuidance(key: k, finger: finger, homeKey: homeKey, motion: .tap, moveHint: "基准位 [\(displayHome)] 直接轻按")
        }
        if k == "g" || k == "'" {
            return KeyGuidance(key: k, finger: finger, homeKey: homeKey, motion: .right, moveHint: "[\(displayHome)] → [\(displayKey)] 右移轻按")
        }
        if k == "h" {
            return KeyGuidance(key: k, finger: finger, homeKey: homeKey, motion: .left, moveHint: "[\(displayHome)] → [\(displayKey)] 左移轻按")
        }
        if topRowKeys.contains(k) {
            return KeyGuidance(key: k, finger: finger, homeKey: homeKey, motion: .up, moveHint: "[\(displayHome)] → [\(displayKey)] 上移轻按")
        }
        if bottomRowKeys.contains(k) {
            return KeyGuidance(key: k, finger: finger, homeKey: homeKey, motion: .down, moveHint: "[\(displayHome)] → [\(displayKey)] 下移轻按")
        }
        return KeyGuidance(key: k, finger: finger, homeKey: homeKey, motion: .tap, moveHint: "按下 [\(displayKey)]")
    }
}
