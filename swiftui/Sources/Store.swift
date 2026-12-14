import Foundation
import SwiftUI
import UserNotifications

let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.locale = Locale(identifier: "fr_FR")
    c.firstWeekday = 2
    return c
}()

func dayKey(_ d: Date) -> String {
    let c = cal.dateComponents([.year, .month, .day], from: d)
    return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
}

func longDate(_ d: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "fr_FR")
    f.dateFormat = "EEEE d MMMM"
    return f.string(from: d).capitalized
}

func shortDate(_ d: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "fr_FR")
    f.dateFormat = "EEE d MMM"
    return f.string(from: d).capitalized
}

struct MowEvent: Identifiable, Hashable {
    let key: String
    let date: Date
    let isMoved: Bool
    let isOverdue: Bool
    var id: String { key }
}

struct PersistedState: Codable {
    var lastMow: Date?
    var freq: Int
    var history: [Date]
    var cancelled: [String]
    var moved: [String: Date]
    var notifHour: Int
    var notifMinute: Int
    var notifEnabled: Bool
    var themeID: String
    var checklist: [String]
    var city: String
    var lat: Double
    var lon: Double
    var useGPS: Bool?
    var appearance: String?
}

@MainActor
final class LawnStore: ObservableObject {
    @Published var lastMow: Date? { didSet { persist(); reschedule() } }
    @Published var freq: Int { didSet { persist(); reschedule() } }
    @Published var history: [Date] { didSet { persist() } }
    @Published var cancelled: Set<String> { didSet { persist(); reschedule() } }
    @Published var moved: [String: Date] { didSet { persist(); reschedule() } }
    @Published var notifHour: Int { didSet { persist(); reschedule() } }
    @Published var notifMinute: Int { didSet { persist(); reschedule() } }
    @Published var notifEnabled: Bool { didSet { persist(); reschedule() } }
    @Published var themeID: String { didSet { persist() } }
    @Published var checklist: Set<String> { didSet { persist() } }
    @Published var city: String { didSet { persist() } }
    @Published var lat: Double { didSet { persist() } }
    @Published var lon: Double { didSet { persist() } }
    @Published var useGPS: Bool { didSet { persist() } }
    @Published var appearance: String { didSet { persist() } }

    private let key = "ln_native_state_v1"

    init() {
        var s = PersistedState(lastMow: nil, freq: 7, history: [], cancelled: [], moved: [:],
                               notifHour: 9, notifMinute: 0, notifEnabled: false, themeID: "foret",
                               checklist: [], city: "Plaisir", lat: 48.8167, lon: 1.9500, useGPS: true, appearance: "auto")
        if let data = UserDefaults.standard.data(forKey: "ln_native_state_v1"),
           let saved = try? JSONDecoder().decode(PersistedState.self, from: data) {
            s = saved
        }
        lastMow = s.lastMow; freq = s.freq; history = s.history
        cancelled = Set(s.cancelled); moved = s.moved
        notifHour = s.notifHour; notifMinute = s.notifMinute; notifEnabled = s.notifEnabled
        themeID = s.themeID; checklist = Set(s.checklist)
        city = s.city; lat = s.lat; lon = s.lon; useGPS = s.useGPS ?? true
        appearance = s.appearance ?? "auto"
    }

    var theme: AppTheme { AppTheme.find(themeID) }
    var scheme: ColorScheme? { appearance == "light" ? .light : appearance == "dark" ? .dark : nil }

    private func persist() {
        let s = PersistedState(lastMow: lastMow, freq: freq, history: history, cancelled: Array(cancelled),
                               moved: moved, notifHour: notifHour, notifMinute: notifMinute,
                               notifEnabled: notifEnabled, themeID: themeID, checklist: Array(checklist),
                               city: city, lat: lat, lon: lon, useGPS: useGPS, appearance: appearance)
        if let data = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    // MARK: Planning

    var events: [MowEvent] {
        guard let base = lastMow else { return [] }
        let today = cal.startOfDay(for: Date())
        let start = cal.startOfDay(for: base)
        var out: [MowEvent] = []
        var lastOverdue: MowEvent?
        for n in 1...40 {
            guard let orig = cal.date(byAdding: .day, value: n * freq, to: start) else { continue }
            let k = dayKey(orig)
            if cancelled.contains(k) { continue }
            let movedDate = moved[k]
            let d = movedDate.map { cal.startOfDay(for: $0) } ?? orig
            let ev = MowEvent(key: k, date: d, isMoved: movedDate != nil, isOverdue: d < today)
            if d < today { lastOverdue = ev } else { out.append(ev) }
        }
        out.sort { $0.date < $1.date }
        if let o = lastOverdue { out.insert(o, at: 0) }
        return out
    }

    func daysUntil(_ d: Date) -> Int {
        cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: d)).day ?? 0
    }

    func markMowed(on date: Date) {
        let day = cal.startOfDay(for: date)
        if !history.contains(where: { cal.isDate($0, inSameDayAs: day) }) {
            history.append(day)
            history.sort()
        }
        cancelled = []
        moved = [:]
        lastMow = history.max()
    }

    func deleteHistory(_ d: Date) {
        history.removeAll { cal.isDate($0, inSameDayAs: d) }
        cancelled = []
        moved = [:]
        lastMow = history.max()
    }

    func cancel(_ e: MowEvent) { cancelled.insert(e.key) }

    func postpone(_ e: MowEvent, days: Int = 1) {
        if let nd = cal.date(byAdding: .day, value: days, to: e.date) { moved[e.key] = nd }
    }

    // MARK: Notifications

    func enableNotifications() async {
        let ok = (try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        notifEnabled = ok
    }

    func reschedule() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard notifEnabled else { return }
        let now = Date()
        for ev in events.prefix(20) {
            if let day = cal.date(bySettingHour: notifHour, minute: notifMinute, second: 0, of: ev.date), day > now {
                add(center, id: "d-\(ev.key)", body: "Jour de tonte — \(shortDate(ev.date))", at: day)
            }
            if let eveDay = cal.date(byAdding: .day, value: -1, to: ev.date),
               let eve = cal.date(bySettingHour: 20, minute: 0, second: 0, of: eveDay), eve > now {
                add(center, id: "e-\(ev.key)", body: "Tonte demain — \(shortDate(ev.date))", at: eve)
            }
        }
    }

    private func add(_ center: UNUserNotificationCenter, id: String, body: String, at date: Date) {
        let c = UNMutableNotificationContent()
        c.title = "LawnNotifier"
        c.body = body
        c.sound = .default
        let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: c, trigger: trigger))
    }
}
