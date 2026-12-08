import Foundation
import StoreKit
import Capacitor

/// StoreKit 2 bridge for the Remind Me subscription.
///
/// App Store Connect products (created separately; this plugin only reads them):
///   - "remindme_annual" — $29.99 per year
///   - "remindme_weekly" — $0.99 per week
/// Each carries a 7-day free trial as an Apple introductory offer. The app itself
/// adds no extra trial days in code: the 14-day span the user sees comes from the
/// app's own 7-day trial plus Apple's 7-day introductory offer.
///
/// The JS side reaches this plugin through subscriptions.js as
/// window.shijiSubscription (products / purchase / restore / entitlement).
@objc(ShijiSubscriptionPlugin)
class ShijiSubscriptionPlugin: CAPPlugin, CAPBridgedPlugin {
    let identifier = "ShijiSubscriptionPlugin"
    let jsName = "ShijiSubscription"
    let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "products", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "purchase", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "restore", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "entitlement", returnType: CAPPluginReturnPromise)
    ]

    /// Product IDs of the two auto-renewable subscriptions.
    static let productIDs: Set<String> = ["remindme_annual", "remindme_weekly"]

    private var transactionUpdatesTask: Task<Void, Never>?

    override func load() {
        ensureTransactionListener()
    }

    deinit {
        transactionUpdatesTask?.cancel()
    }

    /// Starts the Transaction.updates listener once. It finishes every transaction
    /// the App Store reports so none linger unfinished, and tells the web view the
    /// subscription state may have changed.
    private func ensureTransactionListener() {
        guard transactionUpdatesTask == nil else { return }
        transactionUpdatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                switch result {
                case .verified(let transaction):
                    await transaction.finish()
                case .unverified(let transaction, _):
                    await transaction.finish()
                }
                if let plugin = self {
                    await MainActor.run {
                        plugin.notifyListeners("subscriptionChanged", data: [:])
                    }
                }
            }
        }
    }

    /// The user's active subscription among the app's products, if any.
    /// A transaction only counts when it is verified, not revoked, and not expired.
    private func currentEntitlement() async -> (subscribed: Bool, productID: String?, expiresAt: Date?) {
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            guard Self.productIDs.contains(transaction.productID) else { continue }
            if transaction.revocationDate != nil { continue }
            if let expiration = transaction.expirationDate, expiration <= Date() { continue }
            return (true, transaction.productID, transaction.expirationDate)
        }
        return (false, nil, nil)
    }

    private func entitlementResult(_ entitlement: (subscribed: Bool, productID: String?, expiresAt: Date?)) -> [String: Any] {
        var result: [String: Any] = ["subscribed": entitlement.subscribed]
        if let productID = entitlement.productID { result["productId"] = productID }
        if let expiresAt = entitlement.expiresAt { result["expiresAt"] = expiresAt.timeIntervalSince1970 }
        return result
    }

    @objc func products(_ call: CAPPluginCall) {
        ensureTransactionListener()
        Task {
            do {
                let products = try await Product.products(for: Array(Self.productIDs))
                let list: [[String: Any]] = products.map { product in
                    [
                        "id": product.id,
                        "displayName": product.displayName,
                        "description": product.description,
                        "price": (product.price as NSDecimalNumber).doubleValue,
                        "priceString": product.displayPrice
                    ]
                }
                call.resolve(["products": list])
            } catch {
                call.resolve(["products": [], "error": error.localizedDescription])
            }
        }
    }

    @objc func purchase(_ call: CAPPluginCall) {
        ensureTransactionListener()
        guard let productID = call.getString("productId"), Self.productIDs.contains(productID) else {
            call.reject("Unknown product")
            return
        }
        Task {
            do {
                guard let product = try await Product.products(for: [productID]).first else {
                    call.resolve(["purchased": false, "error": "product-unavailable"])
                    return
                }
                let result = try await product.purchase()
                switch result {
                case .success(let verification):
                    switch verification {
                    case .verified(let transaction):
                        await transaction.finish()
                        let entitlement = await currentEntitlement()
                        call.resolve(["purchased": true, "subscribed": entitlement.subscribed, "productId": transaction.productID])
                    case .unverified:
                        call.resolve(["purchased": false, "error": "unverified"])
                    }
                case .userCancelled:
                    call.resolve(["purchased": false, "cancelled": true])
                case .pending:
                    call.resolve(["purchased": false, "pending": true])
                @unknown default:
                    call.resolve(["purchased": false, "error": "unknown"])
                }
            } catch {
                call.resolve(["purchased": false, "error": error.localizedDescription])
            }
        }
    }

    @objc func restore(_ call: CAPPluginCall) {
        ensureTransactionListener()
        Task {
            do {
                try await AppStore.sync()
                call.resolve(entitlementResult(await currentEntitlement()))
            } catch {
                call.resolve(["subscribed": false, "error": error.localizedDescription])
            }
        }
    }

    @objc func entitlement(_ call: CAPPluginCall) {
        ensureTransactionListener()
        Task {
            call.resolve(entitlementResult(await currentEntitlement()))
        }
    }
}
