import SwiftUI

enum Theme {
    static let bg = Color(hex: "050507")
    static let card = Color(hex: "0f0f14")
    static let card2 = Color(hex: "16161d")
    static let card3 = Color(hex: "1d1d26")
    static let border = Color.white.opacity(0.08)
    static let border2 = Color.white.opacity(0.16)
    static let accent = Color(hex: "ff375f")
    static let accent2 = Color(hex: "ff5a7a")
    static let success = Color(hex: "22c55e")
    static let danger = Color(hex: "ef4444")
    static let warning = Color(hex: "f59e0b")
    static let blue = Color(hex: "4f7cff")
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255, opacity: Double(a)/255)
    }
}