import SwiftUI

struct AppColors {
    static let background = Color(hex: "#0F172A") // rgb(15,23,42)
    static let surface = Color(hex: "#1E293B")    // rgb(30,41,59)
    static let surfaceLight = Color(hex: "#243249")
    static let primary = Color(hex: "#4A90E2")
    static let primaryHover = Color(hex: "#357ABD")
    static let accent = Color(hex: "#F8D34A") // warm yellow CTA
    static let accentDark = Color(hex: "#D9A300")
    static let outline = Color.white.opacity(0.06)
    static let muted = Color(hex: "#8EA1C0")
}

struct AppShadows {
    static let soft = ShadowStyle(color: Color.black.opacity(0.35), radius: 12, y: 8)
    static let glow = ShadowStyle(color: AppColors.primary.opacity(0.4), radius: 18, y: 10)
}

struct ShadowStyle {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat

    init(color: Color, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) {
        self.color = color
        self.radius = radius
        self.x = x
        self.y = y
    }
}

extension View {
    func cardBackground() -> some View {
        self
            .padding(.horizontal, 2)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(AppColors.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(AppColors.outline, lineWidth: 1)
            )
    }

    func elevatedShadow(_ style: ShadowStyle = AppShadows.soft) -> some View {
        shadow(color: style.color, radius: style.radius, x: style.x, y: style.y)
    }

    func gradientTile(colors: [Color]) -> some View {
        self.background(
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.04))
                .blendMode(.overlay)
        )
        .cornerRadius(20)
        .elevatedShadow()
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.replacingOccurrences(of: "#", with: "")
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xff, (int >> 8) & 0xff, int & 0xff)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xff, (int >> 16) & 0xff, (int >> 8) & 0xff, int & 0xff)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB,
                  red: Double(r) / 255,
                  green: Double(g) / 255,
                  blue: Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}
