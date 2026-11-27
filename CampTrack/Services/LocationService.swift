import Foundation
import Combine
import CoreLocation

struct LocationVerificationResult {
    let verified: Bool
    let distanceMeters: Double?
    let coordinate: CLLocationCoordinate2D?
    let summary: String
}

@MainActor
final class LocationService: NSObject, ObservableObject {
    @Published private(set) var authorizationStatus: CLAuthorizationStatus
    @Published private(set) var currentLocation: CLLocation?
    @Published private(set) var locationError: String?

    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation?, Never>?

    override init() {
        self.authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    func refreshLocation() async -> CLLocation? {
        locationError = nil
        let status = manager.authorizationStatus
        authorizationStatus = status

        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if status == .denied || status == .restricted {
            locationError = "Location access is denied. Enable it in Settings to verify camp geofence."
            return nil
        }

        if let recent = manager.location,
           Date().timeIntervalSince(recent.timestamp) < 30 {
            currentLocation = recent
            return recent
        }

        return await withCheckedContinuation { continuation in
            self.continuation?.resume(returning: nil)
            self.continuation = continuation
            self.manager.requestLocation()
        }
    }

    func verifyLocation(against config: CampConfig) async -> LocationVerificationResult {
        guard let location = await refreshLocation() else {
            return LocationVerificationResult(
                verified: false,
                distanceMeters: nil,
                coordinate: nil,
                summary: locationError ?? "Location unavailable"
            )
        }

        let venue = CLLocation(latitude: config.latitude, longitude: config.longitude)
        let distance = location.distance(from: venue)
        let verified = distance <= config.allowedRadiusMeters
        let formattedDistance = distance >= 1000
            ? String(format: "%.2f km", distance / 1000)
            : String(format: "%.0f m", distance)

        let summary = verified
            ? "Verified within camp (\(formattedDistance) from venue)"
            : "Outside camp geofence (\(formattedDistance) away; limit \(Int(config.allowedRadiusMeters)) m)"

        return LocationVerificationResult(
            verified: verified,
            distanceMeters: distance,
            coordinate: location.coordinate,
            summary: summary
        )
    }
}

extension LocationService: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor [weak self] in
            self?.authorizationStatus = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let latest = locations.last
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.currentLocation = latest
            self.continuation?.resume(returning: latest)
            self.continuation = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.locationError = error.localizedDescription
            self.continuation?.resume(returning: nil)
            self.continuation = nil
        }
    }
}
