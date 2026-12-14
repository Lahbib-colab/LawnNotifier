import SwiftUI

@main
struct LawnNotifierApp: App {
    @StateObject private var store = LawnStore()
    @StateObject private var wx = WeatherService()
    @StateObject private var session = MowSession()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(wx)
                .environmentObject(session)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: LawnStore
    @EnvironmentObject var wx: WeatherService
    @AppStorage("ln_native_tab") private var tab = 0
    @Environment(\.scenePhase) private var phase

    var body: some View {
        TabView(selection: $tab) {
            PlanView().tabItem { Label("Planifier", systemImage: "calendar") }.tag(0)
            HistoryView().tabItem { Label("Historique", systemImage: "clock.arrow.circlepath") }.tag(1)
            TipsView().tabItem { Label("Conseils", systemImage: "leaf") }.tag(2)
            WeatherView().tabItem { Label("Météo", systemImage: "cloud.sun") }.tag(3)
            SettingsView().tabItem { Label("Réglages", systemImage: "gearshape") }.tag(4)
        }
        .tint(store.theme.accent)
        .preferredColorScheme(store.scheme)
        .fontDesign(.rounded)
        .task { await wx.refresh(store) }
        .onChange(of: phase) { _, new in
            if new == .active, Date().timeIntervalSince(wx.updated ?? .distantPast) > 1800 {
                Task { await wx.refresh(store) }
            }
        }
    }
}
