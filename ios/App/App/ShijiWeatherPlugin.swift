import Capacitor
import CoreLocation
import UIKit
import WeatherKit

@objc(ShijiWeatherPlugin)
class ShijiWeatherPlugin: CAPPlugin, CAPBridgedPlugin {
    let identifier = "ShijiWeatherPlugin"
    let jsName = "ShijiWeather"
    let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "getLocationAuthorization", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getCurrent", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openSettings", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openLegalAttribution", returnType: CAPPluginReturnPromise)
    ]

    @MainActor private lazy var location = WeatherLocation()

    @objc func getLocationAuthorization(_ call: CAPPluginCall) {
        Task { @MainActor in
            guard #available(iOS 16.0, *) else {
                call.resolve(["state": "unsupported"])
                return
            }
            call.resolve(["state": location.authorizationState])
        }
    }

    @objc func getCurrent(_ call: CAPPluginCall) {
        let requestPermission = call.getBool("requestPermission") ?? false
        Task { @MainActor in
            guard #available(iOS 16.0, *) else {
                call.resolve(["state": "unsupported"])
                return
            }

            guard let position = await location.position(requestPermission: requestPermission) else {
                let state = location.authorizationState
                call.resolve(["state": state == "authorized" ? "unavailable" : state])
                return
            }

            do {
                let service = WeatherService.shared
                async let current = service.weather(for: position, including: .current)
                async let attribution = service.attribution
                let (weather, credit) = try await (current, attribution)
                let temperature = weather.temperature.formatted(
                    .measurement(width: .abbreviated, usage: .weather,
                                 numberFormatStyle: .number.precision(.fractionLength(0)))
                )
                let configuration = UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)
                let symbol = UIImage(systemName: weather.symbolName, withConfiguration: configuration)?
                    .withTintColor(.systemBrown, renderingMode: .alwaysOriginal)
                var result: [String: Any] = [
                    "state": "ready",
                    "temperature": temperature,
                    "condition": weather.condition.description,
                    "markURL": credit.combinedMarkLightURL.absoluteString,
                    "legalURL": credit.legalPageURL.absoluteString
                ]
                if let symbol {
                    let renderer = UIGraphicsImageRenderer(size: symbol.size)
                    let png = renderer.pngData { _ in symbol.draw(at: .zero) }
                    result["icon"] = "data:image/png;base64," + png.base64EncodedString()
                }
                call.resolve(result)
            } catch {
                call.resolve(["state": "unavailable"])
            }
        }
    }

    @objc func openSettings(_ call: CAPPluginCall) {
        Task { @MainActor in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                await UIApplication.shared.open(url)
            }
            call.resolve()
        }
    }

    // WeatherKit Guideline 5.2.5: the legal attribution page must open
    // externally when the attribution is tapped.
    @objc func openLegalAttribution(_ call: CAPPluginCall) {
        Task { @MainActor in
            if let url = URL(string: "https://weatherkit.apple.com/legal-attribution.html") {
                await UIApplication.shared.open(url)
            }
            call.resolve()
        }
    }
}

@MainActor
private final class WeatherLocation: NSObject, @preconcurrency CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var pending: CheckedContinuation<CLLocation?, Never>?
    private var timeout: Task<Void, Never>?
    private var locating = false

    override init() {
        super.init()
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.delegate = self
    }

    var authorizationState: String {
        switch manager.authorizationStatus {
        case .notDetermined: return "permissionRequired"
        case .denied, .restricted: return "denied"
        case .authorizedAlways, .authorizedWhenInUse: return "authorized"
        @unknown default: return "unavailable"
        }
    }

    func position(requestPermission: Bool) async -> CLLocation? {
        guard pending == nil else { return nil }
        if manager.authorizationStatus == .notDetermined && !requestPermission { return nil }

        return await withCheckedContinuation { continuation in
            pending = continuation
            if manager.authorizationStatus == .notDetermined {
                manager.requestWhenInUseAuthorization()
            } else {
                requestLocationIfAuthorized()
            }
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if manager.authorizationStatus != .notDetermined {
            requestLocationIfAuthorized()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        finish(locations.last)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(nil)
    }

    private func requestLocationIfAuthorized() {
        guard pending != nil, !locating else { return }
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            locating = true
            manager.requestLocation()
            timeout = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 12_000_000_000)
                guard !Task.isCancelled else { return }
                self?.manager.stopUpdatingLocation()
                self?.finish(nil)
            }
        default:
            finish(nil)
        }
    }

    private func finish(_ location: CLLocation?) {
        timeout?.cancel()
        timeout = nil
        locating = false
        let continuation = pending
        pending = nil
        continuation?.resume(returning: location)
    }
}
