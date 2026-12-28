import Foundation
import CoreLocation

/// Pembungkus CLLocationManager: GPS akurasi tinggi + heading, mendukung latar belakang.
final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    var onLocation: ((CLLocation) -> Void)?
    var onHeading: ((CLHeading) -> Void)?
    var onAuthorization: ((CLAuthorizationStatus) -> Void)?

    var authorizationStatus: CLAuthorizationStatus { manager.authorizationStatus }

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = 2
        manager.activityType = .otherNavigation
        manager.pausesLocationUpdatesAutomatically = false
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.headingFilter = 2
        manager.headingOrientation = .portrait
    }

    /// Meminta izin bila perlu lalu memulai update lokasi + heading.
    func start() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse:
            manager.requestAlwaysAuthorization()
            beginUpdates()
        case .authorizedAlways:
            beginUpdates()
        default:
            break
        }
    }

    /// Minta izin "Always" (dibutuhkan agar GPS tetap berjalan saat iPhone terkunci).
    func requestAlwaysIfNeeded() {
        if manager.authorizationStatus == .authorizedWhenInUse {
            manager.requestAlwaysAuthorization()
        }
    }

    func resumeIfAuthorized() {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            beginUpdates()
        default:
            break
        }
    }

    func setActivityType(for mode: VehicleMode) {
        switch mode {
        case .hike, .walk, .bike:
            manager.activityType = .fitness
        default:
            manager.activityType = .automotiveNavigation
        }
    }

    private func beginUpdates() {
        manager.startUpdatingLocation()
        manager.startUpdatingHeading()
    }

    /// Hentikan pembaruan lokasi & heading (mis. saat aplikasi ditutup paksa).
    func stop() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        onAuthorization?(status)
        switch status {
        case .authorizedWhenInUse:
            manager.requestAlwaysAuthorization()
            beginUpdates()
        case .authorizedAlways:
            beginUpdates()
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        guard last.horizontalAccuracy >= 0 else { return }
        onLocation?(last)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        guard newHeading.headingAccuracy >= 0 else { return }
        onHeading?(newHeading)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Diabaikan: GPS bisa sementara tidak tersedia di dalam ruangan.
    }
}
