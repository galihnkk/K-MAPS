import Foundation
import ActivityKit

/// Mengelola Live Activity navigasi (Dynamic Island + Lock Screen).
final class LiveActivityManager {
    private var activity: Activity<NavActivityAttributes>?
    private var lastState: NavActivityAttributes.ContentState?
    private var lastAttributes: NavActivityAttributes?
    private var lastUpdate = Date.distantPast
    private var lastActivityEnd = Date.distantPast

    init() {
        if let existing = Activity<NavActivityAttributes>.activities.first {
            activity = existing
            lastAttributes = existing.attributes
        }
    }

    static func contentState(from hud: NavHUD) -> NavActivityAttributes.ContentState {
        let street = hud.nextStreet.isEmpty ? hud.streetName : hud.nextStreet
        let eta = hud.active
            ? (hud.arrivalTime.isEmpty ? hud.etaText : "Tiba \(hud.arrivalTime) • \(hud.etaText)")
            : ""
        return NavActivityAttributes.ContentState(
            maneuver: hud.maneuver,
            distanceText: hud.distanceText,
            instruction: hud.instruction,
            streetName: street,
            etaText: eta,
            remainingText: hud.remainingText,
            speedLimit: hud.speedLimit,
            overspeed: hud.overspeed,
            offRoute: hud.offRoute
        )
    }

    /// Mulai activity baru (atau ganti bila tujuan/kendaraan berubah), lalu perbarui state.
    func update(hud: NavHUD, destination: String, vehicle: String, force: Bool = false) {
        guard hud.active else { return }
        let attrs = NavActivityAttributes(destination: destination, vehicle: vehicle)
        let state = Self.contentState(from: hud)

        if activity != nil && lastAttributes != attrs {
            end()
        }

        if activity == nil {
            // Cegah restart beruntun saat activity baru saja diakhiri.
            guard Date().timeIntervalSince(lastActivityEnd) > 0.5 else { return }
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
            do {
                let content = ActivityContent(state: state, staleDate: nil)
                activity = try Activity.request(attributes: attrs, content: content)
                lastAttributes = attrs
                lastState = state
                lastUpdate = Date()
            } catch {
                print("[LiveActivity] gagal memulai: \(error.localizedDescription)")
            }
            return
        }

        guard let activity else { return }
        if !force {
            if state == lastState { return }
            if Date().timeIntervalSince(lastUpdate) < 1.5 { return }
        }
        lastState = state
        lastUpdate = Date()
        let content = ActivityContent(state: state, staleDate: nil)
        Task { await activity.update(content) }
    }

    func end() {
        guard let activity else { return }
        self.activity = nil
        lastState = nil
        lastAttributes = nil
        lastActivityEnd = Date()
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    /// Akhiri semua Live Activity K-Maps, termasuk sisa proses sebelumnya (mis. setelah tutup paksa).
    func endAll() {
        activity = nil
        lastState = nil
        lastAttributes = nil
        lastActivityEnd = Date()
        let active = Activity<NavActivityAttributes>.activities
        guard !active.isEmpty else { return }
        Task {
            for item in active {
                await item.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
