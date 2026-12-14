import SwiftUI
import Charts
import CoreLocation

// MARK: Historique

struct Interval: Identifiable {
    let id: Date
    let days: Int
}

struct HistoryView: View {
    @EnvironmentObject var store: LawnStore

    private var intervals: [Interval] {
        let s = store.history.sorted()
        guard s.count > 1 else { return [] }
        return zip(s, s.dropFirst()).map {
            Interval(id: $1, days: cal.dateComponents([.day], from: $0, to: $1).day ?? 0)
        }
    }

    private var average: Int {
        guard !intervals.isEmpty else { return 0 }
        return intervals.map { $0.days }.reduce(0, +) / intervals.count
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if intervals.isEmpty {
                        Text("Ajoute au moins deux tontes pour voir la courbe des intervalles.")
                            .foregroundStyle(.secondary)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Intervalle moyen : \(average) jours").font(.headline)
                            Chart {
                                ForEach(intervals) { i in
                                    LineMark(x: .value("Date", i.id, unit: .day), y: .value("Jours", i.days))
                                        .interpolationMethod(.catmullRom)
                                        .foregroundStyle(store.theme.accent)
                                    PointMark(x: .value("Date", i.id, unit: .day), y: .value("Jours", i.days))
                                        .foregroundStyle(store.theme.accent)
                                }
                                RuleMark(y: .value("Objectif", store.freq))
                                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(height: 160)
                            Text("Pointillés : objectif de \(store.freq) jours").font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 6)
                    }
                }
                Section("Tontes (\(store.history.count))") {
                    if store.history.isEmpty {
                        Text("Aucune tonte enregistrée").foregroundStyle(.secondary)
                    }
                    ForEach(store.history.sorted(by: >), id: \.self) { d in
                        Text(longDate(d))
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) { store.deleteHistory(d) } label: {
                                    Label("Supprimer", systemImage: "trash")
                                }
                            }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(ThemeBackground())
            .navigationTitle("Historique")
        }
    }
}

// MARK: Conseils

struct TipsView: View {
    @EnvironmentObject var store: LawnStore

    private let checklist = [
        "Affûter ou changer la lame",
        "Vérifier huile, batterie ou carburant",
        "Retirer cailloux et branches du terrain",
        "Régler la hauteur de coupe",
        "Nettoyer le dessous du carter",
        "Ranger la tondeuse propre et sèche"
    ]

    private var seasonTips: (String, [String]) {
        switch cal.component(.month, from: Date()) {
        case 3, 4, 5:
            return ("Printemps", ["Pousse rapide : tondez toutes les semaines, coupe à 4 cm.",
                                  "Laissez les tontes au sol les premières fois pour enrichir le sol.",
                                  "Tondez quand l'herbe est sèche, de préférence le matin."])
        case 6, 7, 8:
            return ("Été", ["Montez la coupe à 6 cm pour protéger les racines.",
                            "Tondez en fin de journée pour limiter le stress hydrique.",
                            "Arrosez le soir, rarement mais copieusement."])
        case 9, 10, 11:
            return ("Automne", ["Ramassez les feuilles pour que l'herbe respire.",
                                "Espacez les tontes et baissez progressivement la coupe.",
                                "Dernière tonte avant les gelées, à environ 4 cm."])
        default:
            return ("Hiver", ["Évitez de tondre ou de marcher sur l'herbe gelée.",
                              "C'est le moment d'entretenir la tondeuse : lame, huile, nettoyage.",
                              "Aérez et planifiez la saison prochaine."])
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    SectionTitle("Conseils de saison — \(seasonTips.0)")
                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(seasonTips.1, id: \.self) { t in
                                Label(t, systemImage: "leaf.fill")
                                    .labelStyle(TipLabelStyle(color: store.theme.accent))
                            }
                        }
                    }
                    SectionTitle("Check-list avant tonte")
                    Card {
                        VStack(spacing: 0) {
                            ForEach(Array(checklist.enumerated()), id: \.element) { idx, item in
                                let on = store.checklist.contains(item)
                                Button {
                                    if on { store.checklist.remove(item) } else { store.checklist.insert(item) }
                                } label: {
                                    HStack {
                                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(on ? store.theme.accent : .secondary)
                                        Text(item)
                                            .strikethrough(on, color: .secondary).foregroundStyle(.primary)
                                        Spacer()
                                    }
                                    .padding(.vertical, 10)
                                }
                                .buttonStyle(.plain)
                                if idx < checklist.count - 1 { Divider() }
                            }
                        }
                    }
                    Button("Réinitialiser la check-list") { store.checklist = [] }
                        .font(.footnote)
                }
                .padding(16)
            }
            .background(ThemeBackground())
            .navigationTitle("Conseils")
        }
    }
}

struct TipLabelStyle: LabelStyle {
    let color: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .top, spacing: 10) {
            configuration.icon.foregroundStyle(color).font(.footnote).padding(.top, 3)
            configuration.title
        }
    }
}

// MARK: Météo

struct WeatherView: View {
    @EnvironmentObject var store: LawnStore
    @EnvironmentObject var wx: WeatherService
    @State private var query = ""
    @State private var results: [GeoResponse.Place] = []

    private func dayName(_ s: String, index: Int) -> String {
        if index == 0 { return "Auj." }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        guard let d = f.date(from: s) else { return s }
        let o = DateFormatter()
        o.locale = Locale(identifier: "fr_FR")
        o.dateFormat = "EEE"
        return o.string(from: d).capitalized
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    searchBar
                    if !results.isEmpty { resultsList }
                    content
                }
                .padding(16)
            }
            .background(ThemeBackground())
            .navigationTitle("Météo")
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Rechercher une ville", text: $query)
                .submitLabel(.search)
                .onSubmit { Task { results = await wx.search(query) } }
            Button {
                store.useGPS = true
                Task { await wx.refresh(store) }
            } label: { Image(systemName: "location.fill") }
        }
        .padding(12)
        .glassCard(radius: 16)
    }

    private var resultsList: some View {
        Card {
            VStack(spacing: 0) {
                ForEach(results) { p in
                    Button {
                        store.useGPS = false
                        store.city = p.name; store.lat = p.latitude; store.lon = p.longitude
                        results = []; query = ""
                        Task { await wx.load(lat: p.latitude, lon: p.longitude) }
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(p.name).foregroundStyle(.primary)
                                Text([p.admin1, p.country].compactMap { $0 }.joined(separator: ", "))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                    Divider()
                }
            }
        }
    }

    @ViewBuilder private var content: some View {
        if let w = wx.data {
            let a = mowAdvice(w.current)
            Card {
                VStack(spacing: 6) {
                    Text(longDate(Date())).font(.subheadline).foregroundStyle(.secondary)
                    Image(systemName: weatherSymbol(w.current.code))
                        .symbolRenderingMode(.multicolor)
                        .font(.system(size: 64))
                        .padding(.vertical, 4)
                    Text("\(Int(w.current.temperature.rounded()))°").font(.system(size: 64, weight: .thin))
                    Text(weatherText(w.current.code)).font(.title3)
                    Label(store.city, systemImage: "mappin.and.ellipse").font(.subheadline).foregroundStyle(.secondary)
                    HStack(spacing: 18) {
                        Label("\(Int(w.current.humidity)) %", systemImage: "humidity")
                        Label("\(Int(w.current.wind.rounded())) km/h", systemImage: "wind")
                        Label(String(format: "%.1f mm", w.current.precipitation), systemImage: "drop")
                    }
                    .font(.footnote).foregroundStyle(.secondary).padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
            }
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: a.symbol).foregroundStyle(a.color).font(.title2)
                VStack(alignment: .leading, spacing: 3) {
                    Text(a.title).font(.headline).foregroundStyle(a.color)
                    Text(a.detail).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .glassCard()
            Card {
                HStack(spacing: 0) {
                    ForEach(0..<min(5, w.daily.time.count), id: \.self) { i in
                        VStack(spacing: 6) {
                            Text(dayName(w.daily.time[i], index: i)).font(.caption.weight(.semibold))
                            Image(systemName: weatherSymbol(w.daily.code[i] ?? 3))
                                .symbolRenderingMode(.multicolor)
                            Text("\(Int((w.daily.tmax[i] ?? 0).rounded()))°").font(.callout.weight(.semibold))
                            Text("\(Int((w.daily.tmin[i] ?? 0).rounded()))°").font(.caption).foregroundStyle(.secondary)
                            Text("\(w.daily.pop[i] ?? 0)%").font(.caption2).foregroundStyle(.cyan)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        } else {
            switch wx.state {
            case .failed(let m):
                Card {
                    VStack(spacing: 10) {
                        Text(m)
                        Button("Réessayer") { Task { await wx.load(lat: store.lat, lon: store.lon) } }
                    }
                }
            default:
                ProgressView("Chargement…").padding(40)
            }
        }
    }
}

// MARK: Réglages

struct SettingsView: View {
    @EnvironmentObject var store: LawnStore
    @EnvironmentObject var wx: WeatherService

    private var notifTime: Binding<Date> {
        Binding(
            get: { cal.date(bySettingHour: store.notifHour, minute: store.notifMinute, second: 0, of: Date()) ?? Date() },
            set: { d in
                store.notifHour = cal.component(.hour, from: d)
                store.notifMinute = cal.component(.minute, from: d)
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Notifications") {
                    Toggle("Rappels de tonte", isOn: Binding(
                        get: { store.notifEnabled },
                        set: { on in
                            if on { Task { await store.enableNotifications() } }
                            else { store.notifEnabled = false }
                        }))
                    DatePicker("Heure du rappel", selection: notifTime, displayedComponents: .hourAndMinute)
                        .environment(\.locale, Locale(identifier: "fr_FR"))
                    Text("Un rappel le jour J et un la veille à 20 h.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Apparence") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 14) {
                        ForEach(AppTheme.all) { t in
                            Button { store.themeID = t.id } label: {
                                VStack(spacing: 6) {
                                    ZStack {
                                        Circle()
                                            .fill(LinearGradient(colors: [t.bgTop, t.accent], startPoint: .topLeading, endPoint: .bottomTrailing))
                                            .frame(width: 46, height: 46)
                                        if store.themeID == t.id {
                                            Circle().stroke(Color.white, lineWidth: 2.5).frame(width: 54, height: 54)
                                        }
                                    }
                                    Text(t.name).font(.caption).foregroundStyle(.primary)
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                }
                Section("Lieu") {
                    Toggle("Utiliser ma position", isOn: Binding(
                        get: { store.useGPS },
                        set: { on in
                            store.useGPS = on
                            Task { await wx.refresh(store) }
                        }))
                    LabeledContent("Ville", value: store.city)
                    Text("Désactive la position pour choisir une ville dans l'onglet Météo.").font(.footnote).foregroundStyle(.secondary)
                }
                Section("À propos") {
                    LabeledContent("Version", value: "10.0 (SwiftUI)")
                }
            }
            .scrollContentBackground(.hidden)
            .background(ThemeBackground())
            .navigationTitle("Réglages")
        }
    }
}
