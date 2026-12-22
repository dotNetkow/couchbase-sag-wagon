import CoreLocation
import Foundation
import SagCore

/// Core Location wrapper. P0 needs "While Using" only. While a request is
/// open it can keep updating (R8, P1): every 50 m or 2 minutes.
@MainActor
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var authorization: CLAuthorizationStatus = .notDetermined
    @Published private(set) var lastFix: GeoFix?
    @Published var demoMile: Double? {
        didSet { UserDefaults.standard.set(demoMile ?? -1, forKey: "demoMile"); applyDemoLocation() }
    }

    private let manager = CLLocationManager()
    private let route: Route?
    private var tracking = false
    private var receivingUpdates = false
    private var timer: Timer?
    private var backgroundSession: CLBackgroundActivitySession?
    var onFixWhileTracking: ((GeoFix) -> Void)?

    init(route: Route?) {
        self.route = route
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        authorization = manager.authorizationStatus
        let saved = UserDefaults.standard.object(forKey: "demoMile") as? Double
        demoMile = (saved ?? 62.4) >= 0 ? (saved ?? 62.4) : nil
    }

    var isDemo: Bool { demoMile != nil }
    var isAllowed: Bool { authorization == .authorizedWhenInUse || authorization == .authorizedAlways }

    func requestPermission() {
        if authorization == .notDetermined { manager.requestWhenInUseAuthorization() }
    }

    /// Asks for one fresh fix (or returns the demo location).
    func refresh() {
        if isDemo { applyDemoLocation(); return }
        requestPermission()
        if isAllowed { manager.requestLocation() }
        beginUpdatesIfPossible()
    }

    /// R8: follow the rider while a request is open. Safe to call repeatedly.
    func startTracking() {
        guard !tracking else { return }
        tracking = true
        timer = Timer.scheduledTimer(withTimeInterval: 120, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        // A fix found before tracking started still belongs on the request.
        if let lastFix { onFixWhileTracking?(lastFix) }
        beginUpdatesIfPossible()
    }

    /// Also called when permission arrives or demo location is turned off
    /// after tracking has started.
    private func beginUpdatesIfPossible() {
        guard tracking, !receivingUpdates, !isDemo, isAllowed else { return }
        receivingUpdates = true
        manager.distanceFilter = 50
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        backgroundSession = CLBackgroundActivitySession()
        manager.startUpdatingLocation()
    }

    func stopTracking() {
        tracking = false
        receivingUpdates = false
        timer?.invalidate(); timer = nil
        manager.stopUpdatingLocation()
        manager.allowsBackgroundLocationUpdates = false
        backgroundSession?.invalidate(); backgroundSession = nil
    }

    private func applyDemoLocation() {
        guard let demoMile, let route else { return }
        let p = route.point(atMile: demoMile)
        let fix = GeoFix(lat: p.lat, lon: p.lon, accuracyM: 5, capturedAt: Date())
        lastFix = fix
        if tracking { onFixWhileTracking?(fix) }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorization = status
            if self.isAllowed && !self.isDemo { self.refresh() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last, loc.horizontalAccuracy >= 0 else { return }
        let fix = GeoFix(lat: loc.coordinate.latitude, lon: loc.coordinate.longitude,
                         accuracyM: loc.horizontalAccuracy, capturedAt: loc.timestamp)
        Task { @MainActor in
            guard !self.isDemo else { return }
            self.lastFix = fix
            if self.tracking { self.onFixWhileTracking?(fix) }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // No fix yet is normal (R3): the request is saved anyway and we keep trying.
    }
}
