import SwiftUI

@main
struct LawnNotifierApp: App {
    @StateObject private var store = LawnStore()
    @StateObject private var wx = WeatherService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(wx)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: LawnStore
    @EnvironmentObject var wx: WeatherService
    @AppStorage("ln_native_tab") private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            PlanView().tabItem { Label("Planifier", systemImage: "calendar") }.tag(0)
            HistoryView().tabItem { Label("Historique", systemImage: "clock.arrow.circlepath") }.tag(1)
            TipsView().tabItem { Label("Conseils", systemImage: "leaf") }.tag(2)
            WeatherView().tabItem { Label("Météo", systemImage: "cloud.sun") }.tag(3)
            SettingsView().tabItem { Label("Réglages", systemImage: "gearshape") }.tag(4)
        }
        .tint(store.theme.accent)
        .task { await wx.load(lat: store.lat, lon: store.lon) }
    }
}
