import SwiftUI

struct PlanView: View {
    @EnvironmentObject var store: LawnStore
    @EnvironmentObject var wx: WeatherService
    @EnvironmentObject var session: MowSession
    @State private var showPicker = false
    @State private var pickDate = Date()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if store.lastMow == nil {
                        onboarding
                    } else {
                        nextCard
                        actions
                        upcoming
                    }
                    SectionTitle("Calendrier")
                    Card { MonthGrid() }
                    SectionTitle("Fréquence")
                    Card { freqPicker }
                }
                .padding(16)
            }
            .background(ThemeBackground())
            .navigationTitle("Planifier")
            .sensoryFeedback(.success, trigger: store.history.count)
            .sheet(isPresented: $showPicker) { pickerSheet }
        }
    }

    private var onboarding: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Label("Bienvenue", systemImage: "leaf.fill").font(.title3.bold())
                Text("Quand as-tu tondu pour la dernière fois ? LawnNotifier calcule ensuite le prochain passage.")
                    .foregroundStyle(.secondary)
                Button { store.markMowed(on: Date()) } label: {
                    Text("Aujourd'hui").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button { showPicker = true } label: {
                    Text("Choisir une date").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var nextContent: some View {
        let ev = store.events.first
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text("PROCHAINE TONTE").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                if let c = wx.data?.current {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(Int(c.temperature.rounded()))°").font(.title2.weight(.semibold))
                        Text(weatherText(c.code)).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            if let ev = ev {
                let n = store.daysUntil(ev.date)
                Text(longDate(ev.date)).font(.title.bold())
                Text(n < 0 ? "En retard de \(-n) j" : n == 0 ? "Aujourd'hui" : n == 1 ? "Demain" : "Dans \(n) jours")
                    .font(.headline)
                    .foregroundStyle(n < 0 ? Color(hex: 0xFF453A) : store.theme.accent)
                if let c = wx.data?.current {
                    let a = mowAdvice(c)
                    Label(a.title, systemImage: a.symbol)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(a.color)
                        .padding(.top, 4)
                }
            } else {
                Text("Aucune tonte planifiée").font(.headline)
            }
        }
        .frame(minHeight: 150, alignment: .topLeading)
    }

    @ViewBuilder private var nextCard: some View {
        let hour = cal.component(.hour, from: Date())
        let isDay = hour >= 7 && hour < 20
        if let c = wx.data?.current {
            ZStack(alignment: .topLeading) {
                WeatherAnimationView(code: c.code, isDay: isDay, sky: true)
                nextContent.padding(16).frame(maxWidth: .infinity, alignment: .leading)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
        } else {
            Card { nextContent }
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Button { store.markMowed(on: Date()) } label: {
                    Label("Tonte faite", systemImage: "checkmark").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button { pickDate = Date(); showPicker = true } label: {
                    Label("Autre date", systemImage: "calendar.badge.clock").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            Button {
                if session.isRunning {
                    Task { await session.stop(); store.markMowed(on: Date()) }
                } else {
                    let c = wx.data?.current
                    session.start(city: store.city,
                                  temp: Int((c?.temperature ?? 0).rounded()),
                                  symbol: weatherSymbol(c?.code ?? 3))
                }
            } label: {
                Label(session.isRunning ? "Terminer la tonte" : "Démarrer la tonte",
                      systemImage: session.isRunning ? "stop.circle.fill" : "play.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(session.isRunning ? .red : store.theme.accent)
        }
        .controlSize(.large)
    }

    private var upcoming: some View {
        VStack(spacing: 8) {
            SectionTitle("À venir")
            Card {
                VStack(spacing: 0) {
                    let list = Array(store.events.prefix(5))
                    ForEach(Array(list.enumerated()), id: \.element.id) { idx, ev in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(shortDate(ev.date)).font(.body.weight(.semibold))
                                if ev.isMoved { Text("Repoussée").font(.caption).foregroundStyle(.orange) }
                                if ev.isOverdue { Text("En retard").font(.caption).foregroundStyle(.red) }
                            }
                            Spacer()
                            Menu {
                                Button { store.postpone(ev) } label: { Label("Repousser d'un jour", systemImage: "arrow.right.circle") }
                                Button(role: .destructive) { store.cancel(ev) } label: { Label("Annuler cette tonte", systemImage: "xmark.circle") }
                            } label: {
                                Image(systemName: "ellipsis.circle").font(.title3)
                            }
                        }
                        .padding(.vertical, 10)
                        if idx < list.count - 1 { Divider() }
                    }
                }
            }
        }
    }

    private var freqPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Tondre tous les \(store.freq) jours").font(.headline)
            Picker("Fréquence", selection: $store.freq) {
                ForEach([3, 5, 7, 10, 14], id: \.self) { Text("\($0) j").tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }

    private var pickerSheet: some View {
        NavigationStack {
            DatePicker("Date de la tonte", selection: $pickDate, in: ...Date(), displayedComponents: .date)
                .datePickerStyle(.graphical)
                .environment(\.locale, Locale(identifier: "fr_FR"))
                .padding()
                .navigationTitle("Dernière tonte")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Annuler") { showPicker = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Valider") { store.markMowed(on: pickDate); showPicker = false }
                    }
                }
        }
        .presentationDetents([.medium, .large])
    }
}

struct DayCell: Identifiable {
    let id: Int
    let date: Date?
}

struct MonthGrid: View {
    @EnvironmentObject var store: LawnStore
    @Environment(\.colorScheme) private var scheme
    @State private var month = Date()

    private var title: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "fr_FR")
        f.dateFormat = "LLLL yyyy"
        return f.string(from: month).capitalized
    }

    private var cells: [DayCell] {
        let comps = cal.dateComponents([.year, .month], from: month)
        guard let first = cal.date(from: comps),
              let range = cal.range(of: .day, in: .month, for: first) else { return [] }
        let offset = (cal.component(.weekday, from: first) - cal.firstWeekday + 7) % 7
        var out: [DayCell] = []
        for i in 0..<offset { out.append(DayCell(id: -(i + 1), date: nil)) }
        for d in range {
            out.append(DayCell(id: d, date: cal.date(byAdding: .day, value: d - 1, to: first)))
        }
        return out
    }

    private func shift(_ n: Int) {
        if let m = cal.date(byAdding: .month, value: n, to: month) {
            withAnimation(.easeInOut(duration: 0.2)) { month = m }
        }
    }

    var body: some View {
        let planned = Set(store.events.map { $0.key })
        let done = Set(store.history.map { dayKey($0) })
        let todayKey = dayKey(Date())
        return VStack(spacing: 10) {
            HStack {
                Button { shift(-1) } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text(title).font(.headline)
                Spacer()
                Button { shift(1) } label: { Image(systemName: "chevron.right") }
            }
            HStack(spacing: 0) {
                ForEach(Array(["L", "M", "M", "J", "V", "S", "D"].enumerated()), id: \.offset) { _, s in
                    Text(s).font(.caption2.weight(.semibold)).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 6) {
                ForEach(cells) { cell in
                    if let d = cell.date {
                        let k = dayKey(d)
                        let isPlanned = planned.contains(k)
                        let isDone = done.contains(k)
                        ZStack {
                            if isPlanned {
                                Circle().fill(store.theme.accent)
                            } else if k == todayKey {
                                Circle().stroke(store.theme.accent, lineWidth: 1.5)
                            }
                            Text("\(cal.component(.day, from: d))")
                                .font(.callout.weight(isPlanned || k == todayKey ? .bold : .regular))
                                .foregroundStyle(isPlanned ? (scheme == .dark ? Color.black : Color.white) : Color.primary)
                            if isDone {
                                Circle().fill(Color.secondary).frame(width: 4, height: 4).offset(y: 15)
                            }
                        }
                        .frame(height: 34)
                    } else {
                        Color.clear.frame(height: 34)
                    }
                }
            }
            HStack(spacing: 14) {
                Label("Prévue", systemImage: "circle.fill").foregroundStyle(store.theme.accent)
                Label("Faite", systemImage: "circle.fill").foregroundStyle(.secondary)
            }
            .font(.caption2)
            .labelStyle(.titleAndIcon)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 30).onEnded { v in
                if v.translation.width < -40 { shift(1) }
                else if v.translation.width > 40 { shift(-1) }
            }
        )
    }
}
