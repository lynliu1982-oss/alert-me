import Foundation
import Security
import Capacitor

@objc(UsagePlugin)
public final class UsagePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "UsagePlugin"
    public let jsName = "Usage"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "identity", returnType: CAPPluginReturnPromise)
    ]

    // Process memory: true only for the first call after a cold launch.
    // Backgrounding / WebView reloads keep the process, so they return false.
    private static var coldStartPending = true
    private static let service = "com.lennywang1331.elertme.usage"
    private static let account = "device-id"

    @objc public func identity(_ call: CAPPluginCall) {
        let coldStart = Self.coldStartPending
        Self.coldStartPending = false
        call.resolve(["deviceId": Self.deviceId(), "coldStart": coldStart])
    }

    private static func deviceId() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        if SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
           let data = item as? Data,
           let value = String(data: data, encoding: .utf8), !value.isEmpty {
            return value
        }
        let value = UUID().uuidString
        let add: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
            kSecValueData as String: Data(value.utf8)
        ]
        SecItemDelete(add as CFDictionary)
        SecItemAdd(add as CFDictionary, nil)
        return value
    }
}
