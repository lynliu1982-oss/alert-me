import UIKit
import EventKit
import Capacitor
import AlarmKit
import SwiftUI
import AVFoundation
import Speech

class ShijiBridgeViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(ShijiAlarmsPlugin())
        bridge?.registerPluginInstance(ShijiSpeechPlugin())
        bridge?.registerPluginInstance(ShijiCalendarPlugin())
        bridge?.registerPluginInstance(ShijiWeatherPlugin())
    }
}

@objc(ShijiAlarmsPlugin)
class ShijiAlarmsPlugin: CAPPlugin, CAPBridgedPlugin {
    let identifier = "ShijiAlarmsPlugin"
    let jsName = "ShijiAlarms"
    let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "sync", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestAccess", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openSettings", returnType: CAPPluginReturnPromise)
    ]

    @objc func requestAccess(_ call: CAPPluginCall) {
        guard #available(iOS 26.0, *) else {
            call.resolve(["state": "unsupported"])
            return
        }
        Task { @MainActor in
            let manager = AlarmManager.shared
            do {
                var state = manager.authorizationState
                if state == .notDetermined {
                    state = try await manager.requestAuthorization()
                }
                call.resolve(["state": state == .authorized ? "authorized" : "denied"])
            } catch {
                call.reject("Could not check alarm access", nil, error)
            }
        }
    }

    @objc func openSettings(_ call: CAPPluginCall) {
        Task { @MainActor in
            guard let url = URL(string: UIApplication.openSettingsURLString) else {
                call.resolve(["opened": false])
                return
            }
            let opened = await UIApplication.shared.open(url)
            call.resolve(["opened": opened])
        }
    }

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
                call.reject("Could not update system alarms", nil, error)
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
                    stopButton: AlarmButton(text: "Stop", textColor: .white, systemImageName: "stop.fill")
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

@objc(ShijiSpeechPlugin)
class ShijiSpeechPlugin: CAPPlugin, CAPBridgedPlugin {
    let identifier = "ShijiSpeechPlugin"
    let jsName = "ShijiSpeech"
    let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "start", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "stop", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "diagnostics", returnType: CAPPluginReturnPromise)
    ]

    @MainActor private var finishRecording: (() async throws -> String)?
    @MainActor private var busy = false
    @MainActor private var lastLocale: String?
    @MainActor private var speechStage = "idle"
    @MainActor private var speechError: String?
    @MainActor private var characterCount: Int?
    @MainActor private var firstTextMilliseconds: Int?

    private static func speechLocale(_ call: CAPPluginCall) -> Locale {
        if let requested = call.getString("locale"), ["en-US", "zh-CN"].contains(requested) {
            return Locale(identifier: requested)
        }
        if let preferred = Locale.preferredLanguages.first {
            return Locale(identifier: preferred)
        }
        return .autoupdatingCurrent
    }

    @objc func diagnostics(_ call: CAPPluginCall) {
        Task { @MainActor in
            let requested = Self.speechLocale(call)
            var matched: String?
            var available = false
            if #available(iOS 26.0, *) {
                available = SpeechTranscriber.isAvailable
                if available {
                    matched = await SpeechTranscriber.supportedLocale(equivalentTo: requested)?.identifier
                }
            }
            call.resolve([
                "displayVersion": Bundle.main.object(forInfoDictionaryKey: "AlterMeDisplayVersion") as? String ?? "",
                "preferredLanguage": Locale.preferredLanguages.first ?? "—",
                "requestedLocale": requested.identifier,
                "matchedLocale": matched ?? "—",
                "lastLocale": lastLocale ?? "—",
                "available": available,
                "stage": speechStage,
                "error": speechError ?? "—",
                "characterCount": characterCount.map { String($0) } ?? "—",
                "firstTextMilliseconds": firstTextMilliseconds.map { String($0) } ?? "—"
            ])
        }
    }

    @objc func start(_ call: CAPPluginCall) {
        Task { @MainActor in
            guard #available(iOS 26.0, *), SpeechTranscriber.isAvailable else {
                speechStage = "unavailable"
                call.reject("Apple speech recognition is unavailable on this device.")
                return
            }
            guard !busy, finishRecording == nil else {
                call.reject("The microphone is already in use.")
                return
            }
            busy = true
            defer { busy = false }
            lastLocale = nil
            speechError = nil
            characterCount = nil
            firstTextMilliseconds = nil
            speechStage = "microphonePermission"
            guard await AVAudioApplication.requestRecordPermission() else {
                speechStage = "microphoneDenied"
                call.reject("Allow microphone access in iPhone Settings.")
                return
            }

            speechStage = "localeMatch"
            guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Self.speechLocale(call)) else {
                speechStage = "unsupportedLocale"
                call.reject("Apple speech recognition does not support the current system language.")
                return
            }
            lastLocale = locale.identifier
            let transcriber = SpeechTranscriber(locale: locale, preset: .progressiveTranscription)
            let analyzer = SpeechAnalyzer(modules: [transcriber])
            let session = AVAudioSession.sharedInstance()
            let engine = AVAudioEngine()
            let (inputs, continuation) = AsyncStream<AnalyzerInput>.makeStream()
            var tapInstalled = false
            do {
                speechStage = "speechAssets"
                if let installation = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
                    notifyListeners("speechProgress", data: ["stage": "downloading"])
                    try await installation.downloadAndInstall()
                }
                speechStage = "preparing"
                guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
                    throw CocoaError(.featureUnsupported)
                }
                try await analyzer.prepareToAnalyze(in: format)
                try session.setCategory(.record, mode: .measurement)
                try session.setActive(true)
                try Self.installSpeechTap(on: engine.inputNode, format: format, continuation: continuation)
                tapInstalled = true
                try await analyzer.start(inputSequence: inputs)
                try engine.start()
            } catch {
                if tapInstalled { engine.inputNode.removeTap(onBus: 0) }
                engine.stop()
                continuation.finish()
                await analyzer.cancelAndFinishNow()
                try? session.setActive(false, options: .notifyOthersOnDeactivation)
                recordSpeechError(error)
                call.reject("Could not start speech recognition. Check Speech Diagnostics.", nil, error)
                return
            }

            speechStage = "recording"
            let recordingStart = ProcessInfo.processInfo.systemUptime
            let results = Task { @MainActor in
                var committed = ""
                var current = ""
                for try await result in transcriber.results {
                    let fragment = String(result.text.characters)
                    if result.isFinal {
                        committed += fragment
                        current = ""
                    } else {
                        current = fragment
                    }
                    let text = (committed + current).trimmingCharacters(in: .whitespacesAndNewlines)
                    if !text.isEmpty && self.firstTextMilliseconds == nil {
                        self.firstTextMilliseconds = Int((ProcessInfo.processInfo.systemUptime - recordingStart) * 1000)
                    }
                    self.characterCount = text.count
                    self.notifyListeners("speechProgress", data: ["text": text])
                }
                return (committed + current).trimmingCharacters(in: .whitespacesAndNewlines)
            }

            finishRecording = {
                engine.inputNode.removeTap(onBus: 0)
                engine.stop()
                continuation.finish()
                try? session.setActive(false, options: .notifyOthersOnDeactivation)
                do {
                    try await analyzer.finalizeAndFinishThroughEndOfInput()
                    return try await results.value
                } catch {
                    results.cancel()
                    await analyzer.cancelAndFinishNow()
                    throw error
                }
            }
            call.resolve()
        }
    }

    @available(iOS 26.0, *)
    private static func installSpeechTap(
        on input: AVAudioInputNode,
        format: AVAudioFormat,
        continuation: AsyncStream<AnalyzerInput>.Continuation
    ) throws {
        let source = input.outputFormat(forBus: 0)
        guard source.sampleRate > 0, source.channelCount > 0,
              let converter = AVAudioConverter(from: source, to: format) else {
            throw CocoaError(.featureUnsupported)
        }
        converter.primeMethod = .none
        input.installTap(onBus: 0, bufferSize: 1024, format: source) { buffer, _ in
            let frames = ceil(Double(buffer.frameLength) * format.sampleRate / source.sampleRate)
            guard frames > 0, let output = AVAudioPCMBuffer(
                pcmFormat: format, frameCapacity: AVAudioFrameCount(frames) + 64
            ) else { return }
            var supplied = false
            var error: NSError?
            let status = converter.convert(to: output, error: &error) { _, inputStatus in
                inputStatus.pointee = supplied ? .noDataNow : .haveData
                if supplied { return nil }
                supplied = true
                return buffer
            }
            if status != .error, output.frameLength > 0 {
                continuation.yield(AnalyzerInput(buffer: output))
            }
        }
    }

    @MainActor private func recordSpeechError(_ error: Error) {
        let failure = error as NSError
        speechError = "\(failure.domain) (\(failure.code))"
    }

    @objc func stop(_ call: CAPPluginCall) {
        Task { @MainActor in
            guard let finish = finishRecording, !busy else {
                call.reject("There is no recording to transcribe.")
                return
            }
            busy = true
            finishRecording = nil
            speechStage = "recognizing"
            defer { busy = false }
            do {
                let text = try await finish()
                characterCount = text.count
                speechStage = text.isEmpty ? "empty" : "done"
                call.resolve(["text": text])
            } catch {
                recordSpeechError(error)
                call.reject("Speech recognition failed. Check Speech Diagnostics.", nil, error)
            }
        }
    }
}

@objc(ShijiCalendarPlugin)
class ShijiCalendarPlugin: CAPPlugin, CAPBridgedPlugin {
    let identifier = "ShijiCalendarPlugin"
    let jsName = "ShijiCalendar"
    let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "sync", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openSettings", returnType: CAPPluginReturnPromise)
    ]
    private let store = EKEventStore()
    private let storageKey = "ShijiCalendarEntries"

    @objc func sync(_ call: CAPPluginCall) {
        let events = call.getArray("events", JSObject.self) ?? []
        let ask = call.getBool("askPermission") ?? false
        Task { @MainActor in
            do {
                var status = EKEventStore.authorizationStatus(for: .event)
                if ask && !events.isEmpty {
                    var granted = false
                    if #available(iOS 17.0, *) {
                        if status == .notDetermined || status == .writeOnly {
                            granted = try await store.requestFullAccessToEvents()
                        }
                    } else if status == .notDetermined {
                        granted = try await store.requestAccess(to: .event)
                    }
                    if granted { store.reset() }
                    status = EKEventStore.authorizationStatus(for: .event)
                }
                let authorized: Bool
                if #available(iOS 17.0, *) {
                    authorized = status == .fullAccess
                } else {
                    authorized = status == .authorized
                }
                guard authorized else {
                    let state: String
                    switch status {
                    case .notDetermined: state = "permission"
                    case .restricted: state = "restricted"
                    default: state = "settings"
                    }
                    call.resolve(["state": state])
                    return
                }
                try updateEvents(events)
                call.resolve(["state": "ready"])
            } catch {
                let failure = error as NSError
                let code = failure.domain == "ShijiCalendar" && failure.code == 1
                    ? "NO_WRITABLE_CALENDAR" : nil
                call.reject("Could not sync to Calendar", code, error)
            }
        }
    }

    @objc func openSettings(_ call: CAPPluginCall) {
        Task { @MainActor in
            guard let url = URL(string: UIApplication.openSettingsURLString) else {
                call.resolve(["opened": false])
                return
            }
            let opened = await UIApplication.shared.open(url)
            call.resolve(["opened": opened])
        }
    }

    @MainActor
    private func updateEvents(_ events: [JSObject]) throws {
        let defaults = UserDefaults.standard
        var entries = defaults.dictionary(forKey: storageKey) as? [String: String] ?? [:]
        let desiredIDs = Set(events.compactMap { $0["id"] as? String })
        for (id, identifier) in entries where !desiredIDs.contains(id) {
            if let event = store.event(withIdentifier: identifier), event.url?.absoluteString == "shiji://calendar/" + id {
                try store.remove(event, span: .futureEvents)
            }
            entries.removeValue(forKey: id)
            defaults.set(entries, forKey: storageKey)
        }

        let frequencies: [String: EKRecurrenceFrequency] = [
            "day": .daily, "week": .weekly, "month": .monthly, "year": .yearly
        ]
        for data in events {
            guard let id = data["id"] as? String, let title = data["title"] as? String,
                  let milliseconds = data["startsAt"] as? Double,
                  let marker = URL(string: "shiji://calendar/" + id) else { continue }
            let stored = entries[id].flatMap { store.event(withIdentifier: $0) }
            let existing = stored?.url == marker ? stored : nil
            guard let calendar = existing?.calendar ?? store.defaultCalendarForNewEvents else {
                throw NSError(domain: "ShijiCalendar", code: 1, userInfo: [
                    NSLocalizedDescriptionKey: "No writable calendar"
                ])
            }
            let start = Date(timeIntervalSince1970: milliseconds / 1000)
            let end = start.addingTimeInterval(1800)
            let location = data["location"] as? String ?? ""
            let frequency = frequencies[data["repeat"] as? String ?? ""]
            let interval = max(1, data["repeatInterval"] as? Int ?? 1)
            if let existing, existing.startDate == start, existing.endDate == end,
               existing.title == title, (existing.location ?? "") == location,
               existing.recurrenceRules?.first?.frequency == frequency,
               frequency == nil || existing.recurrenceRules?.first?.interval == interval {
                continue
            }
            let event = existing ?? EKEvent(eventStore: store)
            event.calendar = calendar
            event.url = marker
            event.title = title
            event.location = location.isEmpty ? nil : location
            event.timeZone = TimeZone(identifier: "Asia/Shanghai")
            event.startDate = start
            event.endDate = end
            event.recurrenceRules = frequency.map {
                [EKRecurrenceRule(recurrenceWith: $0, interval: interval, end: nil)]
            }
            try store.save(event, span: .futureEvents)
            entries[id] = event.eventIdentifier
            defaults.set(entries, forKey: storageKey)
        }
    }
}
