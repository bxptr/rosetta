//
//  LocationManager.swift
//  Rosetta
//
//  Manages user location and reverse geocoding for contextual chat
//

import Foundation
import CoreLocation
import Combine

@Observable
class LocationManager: NSObject, CLLocationManagerDelegate {

    // MARK: - Properties

    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()

    var currentLocation: CLLocation?
    var currentCity: String?
    var currentCountry: String?
    var authorizationStatus: CLAuthorizationStatus = .notDetermined

    // MARK: - Initialization

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters // Good enough for city
        authorizationStatus = locationManager.authorizationStatus
    }

    // MARK: - Public Methods

    /// Request location permission
    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }

    /// Start updating location
    func startUpdatingLocation() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            print("⚠️ Location permission not granted")
            return
        }

        locationManager.startUpdatingLocation()
    }

    /// Stop updating location
    func stopUpdatingLocation() {
        locationManager.stopUpdatingLocation()
    }

    /// Get current city name and country
    func getCurrentCity() async -> String? {
        guard let location = currentLocation else {
            return nil
        }

        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)

            if let placemark = placemarks.first {
                let city = placemark.locality ?? placemark.administrativeArea
                let country = placemark.country

                await MainActor.run {
                    self.currentCity = city
                    self.currentCountry = country
                }
                return city
            }
        } catch {
            print("⚠️ Geocoding failed: \(error)")
        }

        return nil
    }

    /// Get formatted location string (City, Country)
    func getFormattedLocation() -> String? {
        if let city = currentCity, let country = currentCountry {
            return "\(city), \(country)"
        } else if let city = currentCity {
            return city
        } else if let country = currentCountry {
            return country
        }
        return nil
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus

        print("📍 Location authorization: \(authorizationStatus.rawValue)")

        switch authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            startUpdatingLocation()
        case .denied, .restricted:
            print("❌ Location access denied")
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }

        currentLocation = location

        print("📍 Location updated: \(location.coordinate.latitude), \(location.coordinate.longitude)")

        // Get city name
        Task {
            _ = await getCurrentCity()
        }

        // Stop after first location to save battery
        stopUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("❌ Location error: \(error.localizedDescription)")
    }
}
