import SwiftUI

// MARK: - Adaptive Color Palette
extension Color {
    private static func adaptive(light: String, dark: String) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light))
        })
    }

    static let sage = Color(hex: "4A7C6F")
    static let sageFill = adaptive(light: "EAF2EF", dark: "1E2E2A")
    static let sageLight = adaptive(light: "D0E8E2", dark: "243D36")
    static let appBackground = adaptive(light: "FAFAF8", dark: "121212")
    static let cardBackground = adaptive(light: "FFFFFF", dark: "1E1E1E")
    static let textPrimary = adaptive(light: "1A2E2A", dark: "F0F0EC")
    static let textSecondary = adaptive(light: "4A5568", dark: "A0AEC0")
    static let textTertiary = adaptive(light: "718096", dark: "6B7A8D")

    static let mood1 = Color(hex: "E05252")
    static let mood2 = Color(hex: "F0923E")
    static let mood3 = Color(hex: "F5C842")
    static let mood4 = Color(hex: "7BC67E")
    static let mood5 = Color(hex: "3DAA5A")

    static let overlayBackground = adaptive(light: "000000", dark: "FFFFFF")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Mood Score Helpers
enum MoodScore: Int16, CaseIterable {
    case rough = 1
    case low = 2
    case okay = 3
    case good = 4
    case great = 5

    var emoji: String {
        switch self {
        case .rough: return "😔"
        case .low: return "😟"
        case .okay: return "😐"
        case .good: return "🙂"
        case .great: return "😊"
        }
    }

    var label: String {
        switch self {
        case .rough: return "Rough"
        case .low: return "Low"
        case .okay: return "Okay"
        case .good: return "Good"
        case .great: return "Great"
        }
    }

    var color: Color {
        switch self {
        case .rough: return .mood1
        case .low: return .mood2
        case .okay: return .mood3
        case .good: return .mood4
        case .great: return .mood5
        }
    }
}

// MARK: - Typography
extension Font {
    static let largeTitle = Font.custom("NewYork-Bold", size: 34, relativeTo: .largeTitle)
    static let appTitle1 = Font.custom("NewYork-Semibold", size: 28, relativeTo: .title)
    static let appTitle2 = Font.system(size: 22, weight: .semibold)
    static let appBody = Font.system(size: 17, weight: .regular)
    static let appCaption = Font.system(size: 13, weight: .regular)
}

// MARK: - Greeting
struct GreetingHelper {
    static func greeting(for date: Date = Date()) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5...11:
            return "Good morning — how are you feeling?"
        case 12...17:
            return "How's your day going?"
        case 18...23:
            return "How was today?"
        default:
            return "Still up — how are you feeling?"
        }
    }
}
