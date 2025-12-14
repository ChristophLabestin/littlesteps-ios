import Foundation
import Combine
import CoreLocation
import WeatherKit

struct WeatherSnapshot: Identifiable {
    let id = UUID()
    let temperatureC: Int
    let description: String
    let symbolName: String
}

@available(iOS 16.0, *)
@MainActor
final class WeatherProvider: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var snapshot: WeatherSnapshot?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var errorMessage: String?

    private let weatherService = WeatherService.shared
    private let locationManager = CLLocationManager()

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestWeather() {
        switch authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            locationManager.requestLocation()
        case .restricted, .denied:
            errorMessage = "Standortfreigabe benötigt, um das Wetter abzurufen."
        @unknown default:
            break
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { await fetchWeather(for: location) }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        errorMessage = error.localizedDescription
    }

    private func fetchWeather(for location: CLLocation) async {
        do {
            let weather = try await weatherService.weather(for: location)
            let temperature = Int(weather.currentWeather.temperature.converted(to: .celsius).value.rounded())
            snapshot = WeatherSnapshot(
                temperatureC: temperature,
                description: String(describing: weather.currentWeather.condition).replacingOccurrences(of: "_", with: " ").capitalized,
                symbolName: weather.currentWeather.symbolName
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
