import UIKit
import StoreKit
import Capacitor

@objc(ReviewKitPlugin)
public final class ReviewKitPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "ReviewKitPlugin"
    public let jsName = "ReviewKit"
    public let pluginMethods = [
        CAPPluginMethod(name: "status", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "dismiss", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openReview", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestRating", returnType: CAPPluginReturnPromise)
    ]

    // Process memory survives WebView reloads and backgrounding, but not a cold launch.
    private static var dismissed = false
    private static var opening = false

    private var identity: (bundle: String, id: String)? {
        guard let bundle = Bundle.main.bundleIdentifier,
              let ids = Bundle.main.object(forInfoDictionaryKey: "ReviewStoreIDs") as? [String: String],
              let id = ids[bundle], let number = UInt64(id), number > 0,
              String(number) == id else { return nil }
        return (bundle, id)
    }

    @objc public func status(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            guard let app = self.identity else {
                call.resolve(["enabled": false])
                return
            }
            let key = "reviewKit." + app.bundle + "." + app.id
            let defaults = UserDefaults.standard
            if defaults.object(forKey: key + ".first") == nil {
                defaults.set(Date().timeIntervalSince1970, forKey: key + ".first")
            }
            call.resolve(["enabled": true, "key": key, "dismissed": Self.dismissed,
                          "opened": defaults.bool(forKey: key + ".opened"),
                          "first": defaults.double(forKey: key + ".first") * 1000])
        }
    }

    @objc public func dismiss(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            Self.dismissed = true
            call.resolve()
        }
    }

    private struct Lookup: Decodable {
        struct Product: Decodable {
            let bundleId: String
            let trackId: UInt64
        }
        let results: [Product]
    }

    private func matchesStore(bundle: String, id: String) async -> Bool {
        if #available(iOS 16.0, *),
           let result = try? await AppTransaction.shared,
           case .verified(let transaction) = result {
            guard transaction.bundleID == bundle else { return false }
            if let appID = transaction.appID { return String(appID) == id }
        }
        // iOS 15 and sandbox receipts may lack a numeric ID. Verify against Apple.
        var lookup = URLComponents(string: "https://itunes.apple.com/lookup")
        lookup?.queryItems = [URLQueryItem(name: "id", value: id)]
        if let country = Locale.current.regionCode {
            lookup?.queryItems?.append(URLQueryItem(name: "country", value: country))
        }
        guard let url = lookup?.url,
              let (data, _) = try? await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 8)),
              let response = try? JSONDecoder().decode(Lookup.self, from: data) else { return false }
        return response.results.contains { $0.bundleId == bundle && String($0.trackId) == id }
    }

    @objc public func openReview(_ call: CAPPluginCall) {
        Task { @MainActor in
            guard let app = self.identity, !Self.opening, !Self.dismissed,
                  let url = URL(string: "https://apps.apple.com/app/id" + app.id + "?action=write-review") else {
                call.resolve(["opened": false])
                return
            }
            Self.opening = true
            defer { Self.opening = false }
            guard await self.matchesStore(bundle: app.bundle, id: app.id),
                  !Self.dismissed, self.bridge?.viewController?.view.window?.windowScene?.activationState == .foregroundActive else {
                call.resolve(["opened": false])
                return
            }
            let opened = await UIApplication.shared.open(url, options: [:])
            if opened {
                UserDefaults.standard.set(true, forKey: "reviewKit." + app.bundle + "." + app.id + ".opened")
            }
            call.resolve(["opened": opened])
        }
    }

    @objc public func requestRating(_ call: CAPPluginCall) {
        Task { @MainActor in
            guard let app = self.identity, !Self.dismissed, !Self.opening,
                  let controller = self.bridge?.viewController, controller.presentedViewController == nil,
                  let scene = controller.view.window?.windowScene, scene.activationState == .foregroundActive else {
                call.resolve()
                return
            }
            let key = "reviewKit." + app.bundle + "." + app.id
            let defaults = UserDefaults.standard
            let now = Date().timeIntervalSince1970
            guard !defaults.bool(forKey: key + ".opened"),
                  now - defaults.double(forKey: key + ".lastRequest") >= 90 * 86400 else {
                call.resolve()
                return
            }
            defaults.set(now, forKey: key + ".lastRequest")
            if #available(iOS 18.0, *) {
                AppStore.requestReview(in: scene)
            } else {
                SKStoreReviewController.requestReview(in: scene)
            }
            call.resolve()
        }
    }
}
