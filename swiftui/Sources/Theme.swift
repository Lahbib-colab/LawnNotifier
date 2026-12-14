import SwiftUI
import UIKit

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

extension Color {
    /// Couleur adaptative clair / sombre.
    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { t in
            let h = t.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((h >> 16) & 0xFF) / 255, green: CGFloat((h >> 8) & 0xFF) / 255,
                           blue: CGFloat(h & 0xFF) / 255, alpha: 1)
        })
    }
}

/// Accent vert (le fond clair/sombre est commun à tous).
struct AppTheme: Identifiable, Equatable {
    let id: String
    let name: String
    let accent: Color
    let bgTop = Color(light: 0xF5F9F4, dark: 0x10211A)
    let bgBottom = Color(light: 0xE4EDE5, dark: 0x060C09)

    static func == (a: AppTheme, b: AppTheme) -> Bool { a.id == b.id }

    static let all: [AppTheme] = [
        AppTheme(id: "emeraude", name: "Émeraude", accent: Color(light: 0x16874A, dark: 0x34D17A)),
        AppTheme(id: "foret",    name: "Forêt",    accent: Color(light: 0x2F6B4A, dark: 0x5DBB8A)),
        AppTheme(id: "sauge",    name: "Sauge",    accent: Color(light: 0x5E8A68, dark: 0xA3CBA9)),
        AppTheme(id: "olive",    name: "Olive",    accent: Color(light: 0x6B8A1F, dark: 0xB4D05A))
    ]

    static func find(_ id: String) -> AppTheme { all.first { $0.id == id } ?? all[0] }
}

struct ThemeBackground: View {
    @EnvironmentObject var store: LawnStore
    var body: some View {
        let t = store.theme
        ZStack {
            LinearGradient(colors: [t.bgTop, t.bgBottom], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [t.accent.opacity(0.16), .clear], center: .topTrailing, startRadius: 0, endRadius: 420)
        }
        .ignoresSafeArea()
    }
}

extension View {
    /// Liquid Glass sur iOS 26+, matériau translucide en dessous.
    @ViewBuilder
    func glassCard(radius: CGFloat = 24) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: .rect(cornerRadius: radius))
        } else {
            self.background(.regularMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.5))
        }
        #else
        self.background(.regularMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.5))
        #endif
    }
}

struct Card<Content: View>: View {
    let content: Content
    init(@ViewBuilder _ content: () -> Content) { self.content = content() }
    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard()
    }
}

struct SectionTitle: View {
    let text: String
    init(_ t: String) { text = t }
    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.leading, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
