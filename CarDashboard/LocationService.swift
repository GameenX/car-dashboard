import CoreLocation
import Foundation

/// Wraps CLLocationManager and keeps the trip statistics shown on the dashboard.
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var authorization: CLAuthorizationStatus
    @Published private(set) var coordinate: CLLocationCoordinate2D?
    /// Current speed in km/h (0 when unknown).
    @Published private(set) var speedKmh: Double = 0
    /// Longitudinal acceleration in m/s², smoothed.
    @Published private(set) var acceleration: Double = 0
    /// Direction of travel, degrees from true north. Falls back to the compass
    /// until the car has moved.
    @Published private(set) var heading: Double?
    /// Altitude above sea level, metres.
    @Published private(set) var altitude: Double?
    /// Horizontal accuracy, metres.
    @Published private(set) var accuracy: Double?
    @Published private(set) var distanceMeters: Double = 0
    @Published private(set) var maxSpeedKmh: Double = 0
    @Published private(set) var movingSeconds: Double = 0
    @Published private(set) var route: [CLLocationCoordinate2D] = []
    /// Incremented on every accepted fix, so views can react to new positions.
    @Published private(set) var updateCount = 0

    var averageSpeedKmh: Double {
        movingSeconds > 1 ? distanceMeters / movingSeconds * 3.6 : 0
    }

    var hasFix: Bool { coordinate != nil }

    private let manager = CLLocationManager()
    private var lastLocation: CLLocation?
    private var lastSpeed: Double = 0
    private var deviceHeading: Double?
    private var courseHeading: Double?

    private static let maxRoutePoints = 4000

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = kCLDistanceFilterNone
        manager.activityType = .automotiveNavigation
        manager.pausesLocationUpdatesAutomatically = false
        manager.headingFilter = 2
    }

    func start() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.startUpdatingLocation()
            if CLLocationManager.headingAvailable() {
                manager.startUpdatingHeading()
            }
        default:
            break
        }
    }

    func resetTrip() {
        distanceMeters = 0
        maxSpeedKmh = 0
        movingSeconds = 0
        route = coordinate.map { [$0] } ?? []
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
        start()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        for location in locations {
            process(location)
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        guard newHeading.headingAccuracy >= 0 else { return }
        deviceHeading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        refreshHeading()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Transient errors (e.g. no signal) are expected; keep the last known values.
    }

    // MARK: - Processing

    private func process(_ location: CLLocation) {
        guard location.horizontalAccuracy >= 0,
              location.timestamp.timeIntervalSinceNow > -10 else { return }

        let previous = lastLocation
        if let previous, location.timestamp <= previous.timestamp { return }

        var speed = location.speed
        if speed < 0 {
            // No Doppler speed: estimate it from the previous fix.
            if let previous {
                let dt = location.timestamp.timeIntervalSince(previous.timestamp)
                speed = dt > 0 ? location.distance(from: previous) / dt : 0
            } else {
                speed = 0
            }
        }
        // Ignore jitter while parked.
        if speed < 0.4 { speed = 0 }

        if let previous {
            let dt = location.timestamp.timeIntervalSince(previous.timestamp)
            if dt > 0.1 && dt < 10 {
                let raw = (speed - lastSpeed) / dt
                acceleration = acceleration * 0.5 + raw * 0.5

                let goodFix = location.horizontalAccuracy <= 30 && previous.horizontalAccuracy <= 30
                if goodFix && speed > 0.8 {
                    distanceMeters += location.distance(from: previous)
                    movingSeconds += dt
                }
            }
        } else {
            acceleration = 0
        }

        let kmh = speed * 3.6
        let speedIsReliable = location.speedAccuracy < 0 || location.speedAccuracy < 3
        if speedIsReliable && location.horizontalAccuracy <= 30 {
            maxSpeedKmh = max(maxSpeedKmh, kmh)
        }

        // GPS course is only meaningful while moving; when stopped keep the last one.
        if location.course >= 0 && speed > 1.5 {
            courseHeading = location.course
        }

        speedKmh = kmh
        lastSpeed = speed
        lastLocation = location
        coordinate = location.coordinate
        accuracy = location.horizontalAccuracy
        altitude = location.verticalAccuracy > 0 ? location.altitude : altitude
        appendToRoute(location)
        refreshHeading()
        updateCount += 1
    }

    private func appendToRoute(_ location: CLLocation) {
        guard location.horizontalAccuracy <= 40 else { return }
        if let last = route.last {
            let lastLocation = CLLocation(latitude: last.latitude, longitude: last.longitude)
            guard location.distance(from: lastLocation) >= 8 else { return }
        }
        route.append(location.coordinate)
        if route.count > Self.maxRoutePoints {
            // Keep memory bounded: thin out the older half of the route.
            let half = route.count / 2
            let thinned = stride(from: 0, to: half, by: 2).map { route[$0] }
            route = thinned + route[half...]
        }
    }

    private func refreshHeading() {
        heading = courseHeading ?? deviceHeading
    }
}
