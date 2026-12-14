import Foundation
import CoreLocation
import SwiftUI

struct WeatherResponse: Decodable {
    struct Current: Decodable {
        let temperature: Double
        let humidity: Double
        let precipitation: Double
        let code: Int
        let wind: Double
        enum CodingKeys: String, CodingKey {
            case temperature = "temperature_2m"
            case humidity = "relative_humidity_2m"
            case precipitation
            case code = "weather_code"
            case wind = "wind_speed_10m"
        }
    }
    struct Daily: Decodable {
        let time: [String]
        let code: [Int?]
        let tmax: [Double?]
        let tmin: [Double?]
        let pop: [Int?]
        enum CodingKeys: String, CodingKey {
            case time
            case code = "weather_code"
            case tmax = "temperature_2m_max"
            case tmin = "temperature_2m_min"
            case pop = "precipitation_probability_max"
        }
    }
    let current: Current
    let daily: Daily
}

struct GeoResponse: Decodable {
    struct Place: Decodable, Identifiable {
        let name: String
        let latitude: Double
        let longitude: Double
        let country: String?
        let admin1: String?
        var id: String { "\(name)\(latitude)\(longitude)" }
    }
    let results: [Place]?
}

enum MowLevel { case ideal, wait, stop }

struct MowAdvice {
    let level: MowLevel
    let title: String
    let detail: String
    var color: Color {
        switch level {
        case .ideal: return Color(hex: 0x30D158)
        case .wait:  return Color(hex: 0xFF9F0A)
        case .stop:  return Color(hex: 0xFF453A)
        }
    }
    var symbol: String {
        switch level {
        case .ideal: return "checkmark.circle.fill"
        case .wait:  return "exclamationmark.triangle.fill"
        case .stop:  return "xmark.octagon.fill"
        }
    }
}

func mowAdvice(_ c: WeatherResponse.Current) -> MowAdvice {
    let stopCodes: Set<Int> = [56, 57, 61, 63, 65, 66, 67, 71, 73, 75, 77, 80, 81, 82, 85, 86, 95, 96, 99]
    let waitCodes: Set<Int> = [45, 48, 51, 53, 55]
    if stopCodes.contains(c.code) || c.precipitation > 0.2 {
        return MowAdvice(level: .stop, title: "Tonte déconseillée",
                         detail: "Pluie ou herbe mouillée : la coupe sera mauvaise et le gazon abîmé.")
    }
    if c.temperature < 10 {
        return MowAdvice(level: .wait, title: "Conditions passables",
                         detail: "Trop froid pour tondre : la pousse est ralentie.")
    }
    if c.temperature > 32 {
        return MowAdvice(level: .wait, title: "Conditions passables",
                         detail: "Forte chaleur : tondez plutôt en fin de journée.")
    }
    if waitCodes.contains(c.code) || c.humidity > 88 {
        return MowAdvice(level: .wait, title: "Conditions passables",
                         detail: "Herbe probablement humide : attendez qu'elle sèche.")
    }
    if c.temperature >= 12 && c.temperature <= 25 && c.humidity < 80 {
        return MowAdvice(level: .ideal, title: "Conditions idéales",
                         detail: "Temps sec et température agréable pour tondre.")
    }
    return MowAdvice(level: .wait, title: "Conditions passables",
                     detail: "Tonte possible, sans être optimale.")
}

func weatherText(_ code: Int) -> String {
    switch code {
    case 0: return "Ciel dégagé"
    case 1: return "Plutôt dégagé"
    case 2: return "Partiellement nuageux"
    case 3: return "Couvert"
    case 45, 48: return "Brouillard"
    case 51, 53, 55: return "Bruine"
    case 56, 57: return "Bruine verglaçante"
    case 61, 63, 65: return "Pluie"
    case 66, 67: return "Pluie verglaçante"
    case 71, 73, 75, 77: return "Neige"
    case 80, 81, 82: return "Averses"
    case 85, 86: return "Averses de neige"
    case 95, 96, 99: return "Orage"
    default: return "—"
    }
}

func weatherSymbol(_ code: Int) -> String {
    switch code {
    case 0: return "sun.max.fill"
    case 1, 2: return "cloud.sun.fill"
    case 3: return "cloud.fill"
    case 45, 48: return "cloud.fog.fill"
    case 51, 53, 55, 56, 57: return "cloud.drizzle.fill"
    case 61, 63, 65, 66, 67: return "cloud.rain.fill"
    case 71, 73, 75, 77, 85, 86: return "cloud.snow.fill"
    case 80, 81, 82: return "cloud.heavyrain.fill"
    case 95, 96, 99: return "cloud.bolt.rain.fill"
    default: return "cloud.fill"
    }
}

@MainActor
final class WeatherService: ObservableObject {
    enum LoadState { case idle, loading, failed(String), ready }
    @Published var state: LoadState = .idle
    @Published var data: WeatherResponse?
    @Published var updated: Date?
    private let locator = LocationFetcher()

    /// Position native (si activée) puis météo.
    func refresh(_ store: LawnStore) async {
        if store.useGPS {
            state = .loading
            if let c = await locator.request() {
                store.lat = c.latitude
                store.lon = c.longitude
                store.city = await placeName(c) ?? "Ma position"
            }
        }
        await load(lat: store.lat, lon: store.lon)
    }

    private func placeName(_ c: CLLocationCoordinate2D) async -> String? {
        let loc = CLLocation(latitude: c.latitude, longitude: c.longitude)
        let marks = try? await CLGeocoder().reverseGeocodeLocation(loc)
        return marks?.first?.locality
    }

    func load(lat: Double, lon: Double) async {
        state = .loading
        let urlStr = "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)"
            + "&current=temperature_2m,relative_humidity_2m,precipitation,weather_code,wind_speed_10m"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max"
            + "&timezone=auto&forecast_days=5"
        guard let url = URL(string: urlStr) else { state = .failed("URL invalide"); return }
        do {
            let (d, _) = try await URLSession.shared.data(from: url)
            data = try JSONDecoder().decode(WeatherResponse.self, from: d)
            updated = Date()
            state = .ready
        } catch {
            state = .failed("Météo indisponible. Vérifie ta connexion.")
        }
    }

    func search(_ q: String) async -> [GeoResponse.Place] {
        guard !q.trimmingCharacters(in: .whitespaces).isEmpty,
              let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://geocoding-api.open-meteo.com/v1/search?name=\(enc)&count=6&language=fr")
        else { return [] }
        do {
            let (d, _) = try await URLSession.shared.data(from: url)
            return try JSONDecoder().decode(GeoResponse.self, from: d).results ?? []
        } catch { return [] }
    }
}

final class LocationFetcher: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var cont: CheckedContinuation<CLLocationCoordinate2D?, Never>?

    func request() async -> CLLocationCoordinate2D? {
        await withCheckedContinuation { (c: CheckedContinuation<CLLocationCoordinate2D?, Never>) in
            finish(nil)
            cont = c
            manager.delegate = self
            switch manager.authorizationStatus {
            case .notDetermined: manager.requestWhenInUseAuthorization()
            case .authorizedAlways, .authorizedWhenInUse: manager.requestLocation()
            default: finish(nil)
            }
        }
    }

    private func finish(_ c: CLLocationCoordinate2D?) {
        cont?.resume(returning: c)
        cont = nil
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        switch m.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: m.requestLocation()
        case .denied, .restricted: finish(nil)
        default: break
        }
    }
    func locationManager(_ m: CLLocationManager, didUpdateLocations l: [CLLocation]) { finish(l.last?.coordinate) }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) { finish(nil) }
}
