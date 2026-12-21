import UIKit
import StoreKit
import Capacitor

@objc(ReviewKitPlugin)
public final class ReviewKitPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "ReviewKitPlugin"
    public let jsName = "ReviewKit"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "status", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "dismiss", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openReview", returnType: CAPPluginReturnPromise)
    ]

    // Process memory survives WebView reloads and backgrounding, but not a cold launch.
    private static var dismissed = false
    private static var opening = false

    private static var identity: (bundle: String, id: String)? {
        guard let bundle = Bundle.main.bundleIdentifier,
              let ids = Bundle.main.object(forInfoDictionaryKey: "ReviewStoreIDs") as? [String: String],
              let id = ids[bundle], let number = UInt64(id), number > 0,
              String(number) == id else { return nil }
        return (bundle, id)
    }

    @objc public func status(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            guard let app = Self.identity else {
                call.resolve(["enabled": false])
                return
            }
            let key = "reviewKit." + app.bundle + "." + app.id
            call.resolve(["enabled": true, "dismissed": Self.dismissed,
                          "opened": UserDefaults.standard.bool(forKey: key + ".opened")])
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
        // No country parameter: the lookup defaults to the US storefront. The
        // app ID is global, but the app is not sold in every storefront (e.g.
        // mainland China, EU), so a device-region lookup returns no results
        // there and would block the review link for those users.
        var lookup = URLComponents(string: "https://itunes.apple.com/lookup")
        lookup?.queryItems = [URLQueryItem(name: "id", value: id)]
        guard let url = lookup?.url,
              let (data, _) = try? await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 8)),
              let response = try? JSONDecoder().decode(Lookup.self, from: data) else { return false }
        return response.results.contains { $0.bundleId == bundle && String($0.trackId) == id }
    }

    @objc public func openReview(_ call: CAPPluginCall) {
        Task { @MainActor in
            guard let app = Self.identity, !Self.opening, !Self.dismissed,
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

    private static var scheduled = false
    private static var due = false

    @MainActor public static func scheduleOnLaunch() {
        guard !scheduled, let app = identity else { return }
        scheduled = true
        let key = "reviewKit." + app.bundle + "." + app.id + ".opened"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        DispatchQueue.main.asyncAfter(wallDeadline: .now() + 60) {
            due = true
            requestIfDue()
        }
    }

    // A foreground return may deliver an outstanding request, never create a new one.
    @MainActor public static func requestIfDue() {
        guard due, let app = identity else { return }
        let key = "reviewKit." + app.bundle + "." + app.id + ".opened"
        if UserDefaults.standard.bool(forKey: key) {
            due = false
            return
        }
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive && $0.windows.contains(where: { $0.isKeyWindow }) })
        else { return }
        if opening || scene.windows.first(where: { $0.isKeyWindow })?.rootViewController?.presentedViewController != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { requestIfDue() }
            return
        }
        due = false
        if #available(iOS 18.0, *) {
            AppStore.requestReview(in: scene)
        } else {
            SKStoreReviewController.requestReview(in: scene)
        }
    }
}
