import Foundation
import ActivityKit

/// Séance de tonte affichée en Live Activity (Dynamic Island + écran verrouillé).
@MainActor
final class MowSession: ObservableObject {
    @Published var isRunning = false
    @Published var startDate: Date?
    private var activity: Activity<LawnActivityAttributes>?

    init() {
        // Reprendre une séance déjà en cours si l'app a été relancée
        if let a = Activity<LawnActivityAttributes>.activities.first {
            activity = a
            startDate = a.content.state.startDate
            isRunning = true
        }
    }

    func start(city: String, temp: Int, symbol: String) {
        let now = Date()
        startDate = now
        isRunning = true
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let state = LawnActivityAttributes.ContentState(startDate: now, temp: temp, symbol: symbol)
        do {
            activity = try Activity<LawnActivityAttributes>.request(attributes: LawnActivityAttributes(city: city),
                                            content: ActivityContent(state: state, staleDate: nil))
        } catch {
            activity = nil
        }
    }

    func stop() async {
        for a in Activity<LawnActivityAttributes>.activities {
            await a.end(nil, dismissalPolicy: .immediate)
        }
        activity = nil
        startDate = nil
        isRunning = false
    }
}
