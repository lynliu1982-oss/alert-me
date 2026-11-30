import UIKit
import Capacitor
import AlarmKit
import SwiftUI

class ShijiBridgeViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(ShijiAlarmsPlugin())
    }
}

@objc(ShijiAlarmsPlugin)
class ShijiAlarmsPlugin: CAPPlugin, CAPBridgedPlugin {
    let identifier = "ShijiAlarmsPlugin"
    let jsName = "ShijiAlarms"
    let pluginMethods: [CAPPluginMethod] = [CAPPluginMethod(name: "sync", returnType: CAPPluginReturnPromise)]

    @objc func sync(_ call: CAPPluginCall) {
        guard #available(iOS 26.0, *) else {
            call.resolve(["state": "unsupported", "scheduled": []])
            return
        }
        let alarms = call.getArray("alarms", JSObject.self) ?? []
        let active = Set(call.getArray("active", String.self) ?? [])
        let ask = call.getBool("askPermission") ?? false
        Task { @MainActor in
            do {
                call.resolve(try await ShijiAlarmScheduler.sync(alarms, active: active, ask: ask))
            } catch {
                call.reject("无法更新系统闹钟", nil, error)
            }
        }
    }
}

@available(iOS 26.0, *)
private struct ShijiAlarmMetadata: AlarmMetadata {}

@available(iOS 26.0, *)
@MainActor
private enum ShijiAlarmScheduler {
    struct Entry: Codable {
        let uuid: UUID
        let revision: String
        let at: Double
    }

    static func sync(_ planned: [JSObject], active: Set<String>, ask: Bool) async throws -> JSObject {
        let manager = AlarmManager.shared
        let defaults = UserDefaults.standard
        let key = "ShijiAlarmEntries"
        var entries = defaults.data(forKey: key).flatMap {
            try? JSONDecoder().decode([String: Entry].self, from: $0)
        } ?? [:]
        var state = manager.authorizationState
        if state == .notDetermined && ask && !planned.isEmpty {
            state = try await manager.requestAuthorization()
        }
        guard state == .authorized else {
            return ["state": "permission", "scheduled": []]
        }

        let systemIDs = Set(try manager.alarms.map(\.id))
        let now = Date().timeIntervalSince1970 * 1000
        let desired = planned.reduce(into: [String: String]()) { result, item in
            if let id = item["id"] as? String, let revision = item["revision"] as? String {
                result[id] = revision
            }
        }
        for (id, entry) in entries {
            if !systemIDs.contains(entry.uuid) {
                entries.removeValue(forKey: id)
            } else if desired[id] != entry.revision && (entry.at > now || !active.contains(entry.revision)) {
                try manager.cancel(id: entry.uuid)
                entries.removeValue(forKey: id)
            }
        }
        defaults.set(try JSONEncoder().encode(entries), forKey: key)

        var scheduled = [String]()
        var failed = false
        for item in planned {
            guard let id = item["id"] as? String,
                  let revision = item["revision"] as? String,
                  let at = item["at"] as? Double,
                  let title = item["title"] as? String,
                  at > now else { continue }
            if entries[id] == nil {
                let entry = Entry(uuid: UUID(), revision: revision, at: at)
                let presentation = AlarmPresentation.Alert(
                    title: LocalizedStringResource(stringLiteral: title),
                    stopButton: AlarmButton(text: "停止", textColor: .white, systemImageName: "stop.fill")
                )
                let attributes = AlarmAttributes(
                    presentation: AlarmPresentation(alert: presentation),
                    metadata: ShijiAlarmMetadata(),
                    tintColor: Color(red: 0.14, green: 0.30, blue: 0.23)
                )
                let configuration = AlarmManager.AlarmConfiguration(
                    schedule: .fixed(Date(timeIntervalSince1970: at / 1000)),
                    attributes: attributes
                )
                // Save the identifier before scheduling so a subsequent launch can reconcile it.
                entries[id] = entry
                defaults.set(try JSONEncoder().encode(entries), forKey: key)
                do {
                    _ = try await manager.schedule(id: entry.uuid, configuration: configuration)
                } catch {
                    entries.removeValue(forKey: id)
                    defaults.set(try JSONEncoder().encode(entries), forKey: key)
                    failed = true
                    continue
                }
            }
            scheduled.append(id)
        }
        return ["state": failed ? "partial" : "ready", "scheduled": scheduled]
    }
}
