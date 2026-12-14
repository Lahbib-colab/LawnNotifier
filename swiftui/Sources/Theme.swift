import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

struct AppTheme: Identifiable, Equatable {
    let id: String
    let name: String
    let accent: Color
    let bgTop: Color
    let bgBottom: Color

    static let all: [AppTheme] = [
        AppTheme(id: "foret",   name: "Forêt",   accent: Color(hex: 0x30D158), bgTop: Color(hex: 0x10231A), bgBottom: Color(hex: 0x060B08)),
        AppTheme(id: "minuit",  name: "Minuit",  accent: Color(hex: 0x0A84FF), bgTop: Color(hex: 0x0B1030), bgBottom: Color(hex: 0x05060F)),
        AppTheme(id: "aurore",  name: "Aurore",  accent: Color(hex: 0xBF5AF2), bgTop: Color(hex: 0x1A0B2E), bgBottom: Color(hex: 0x07040F)),
        AppTheme(id: "ocean",   name: "Océan",   accent: Color(hex: 0x64D2FF), bgTop: Color(hex: 0x06222B), bgBottom: Color(hex: 0x02090C)),
        AppTheme(id: "ambre",   name: "Ambre",   accent: Color(hex: 0xFF9F0A), bgTop: Color(hex: 0x2A1A05), bgBottom: Color(hex: 0x0D0802)),
        AppTheme(id: "onyx",    name: "Onyx",    accent: Color(hex: 0xF2F2F7), bgTop: Color(hex: 0x1C1C1E), bgBottom: Color(hex: 0x000000))
    ]

    static func find(_ id: String) -> AppTheme { all.first { $0.id == id } ?? all[0] }
}

struct ThemeBackground: View {
    @EnvironmentObject var store: LawnStore
    var body: some View {
        let t = store.theme
        ZStack {
            LinearGradient(colors: [t.bgTop, t.bgBottom], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [t.accent.opacity(0.22), .clear], center: .topTrailing, startRadius: 0, endRadius: 380)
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
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
        }
        #else
        self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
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
