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
        bridge?.registerPluginInstance(ReviewKitPlugin())
        bridge?.registerPluginInstance(UsagePlugin())
        bridge?.registerPluginInstance(ShijiSubscriptionPlugin())
    }
}

@objc(ShijiAlarmsPlugin)
class ShijiAlarmsPlugin: CAPPlugin, CAPBridgedPlugin {
    let identifier = "ShijiAlarmsPlugin"
    let jsName = "ShijiAlarms"
    let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "sync", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "recentAdditions", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestAccess", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openSettings", returnType: CAPPluginReturnPromise)
    ]

    @objc func recentAdditions(_ call: CAPPluginCall) {
        guard #available(iOS 26.0, *) else {
            call.resolve(["supported": false, "records": []])
            return
        }
        Task { @MainActor in
            call.resolve(["supported": true, "records": ShijiAlarmScheduler.recentAdditions()])
        }
    }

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
    private static let defaultSound = "WarmMallet15s.caf"
    private static let historyKey = "ShijiAlarmAdditionHistory"
    private static let historyLimit = 10

    private struct Addition: Codable {
        let title: String
        let at: Double
        let addedAt: Double
    }

    private static func loadAdditions() -> [Addition] {
        guard let data = UserDefaults.standard.data(forKey: historyKey) else { return [] }
        let records = (try? JSONDecoder().decode([Addition].self, from: data)) ?? []
        return Array(records.prefix(historyLimit))
    }

    static func recentAdditions() -> [JSObject] {
        loadAdditions().map { ["title": $0.title, "at": $0.at, "addedAt": $0.addedAt] }
    }

    private static func recordAddition(title: String, at: Double) {
        let entry = Addition(title: title, at: at, addedAt: Date().timeIntervalSince1970 * 1000)
        let records = [entry] + Array(loadAdditions().prefix(historyLimit - 1))
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: historyKey)
        }
    }

    struct Entry: Codable {
        let uuid: UUID
        let revision: String
        let at: Double
        let sound: String?
    }

    static func sync(_ planned: [JSObject], active: Set<String>, ask: Bool) async throws -> JSObject {
        let manager = AlarmManager.shared
        let defaults = UserDefaults.standard
        let key = "ShijiAlarmEntries"
        var entries = defaults.data(forKey: key).flatMap {
            try? JSONDecoder().decode([String: Entry].self, from: $0)
        } ?? [:]
        let now = Date().timeIntervalSince1970 * 1000
        let desired = planned.reduce(into: [String: String]()) { result, item in
            if let id = item["id"] as? String, let revision = item["revision"] as? String {
                result[id] = revision
            }
        }
        let obsolete = entries.filter { id, entry in
            if entry.at > now {
                return desired[id] != entry.revision || entry.sound != defaultSound
            }
            return desired[id] != entry.revision && !active.contains(entry.revision)
        }
        var state = manager.authorizationState
        if state == .notDetermined && ask && !planned.isEmpty {
            state = try await manager.requestAuthorization()
        }
        guard state == .authorized else {
            return ["state": "permission", "scheduled": [], "cleanupPending": !obsolete.isEmpty]
        }

        let systemIDs = Set(try manager.alarms.map(\.id))
        var cleanupPending = false
        for (id, entry) in entries {
            if !systemIDs.contains(entry.uuid) {
                entries.removeValue(forKey: id)
            } else if obsolete[id] != nil {
                do {
                    try manager.cancel(id: entry.uuid)
                    entries.removeValue(forKey: id)
                } catch {
                    cleanupPending = true
                }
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
            if let entry = entries[id], entry.revision != revision || entry.sound != defaultSound {
                failed = true
                continue
            }
            if entries[id] == nil {
                let entry = Entry(uuid: UUID(), revision: revision, at: at, sound: defaultSound)
                let presentation = AlarmPresentation.Alert(
                    title: LocalizedStringResource(stringLiteral: title),
                    stopButton: AlarmButton(text: "Stop", textColor: .white, systemImageName: "stop.fill")
                )
                let attributes = AlarmAttributes(
                    presentation: AlarmPresentation(alert: presentation),
                    metadata: ShijiAlarmMetadata(),
                    tintColor: Color(red: 0.965, green: 0.729, blue: 0.165)
                )
                let configuration = AlarmManager.AlarmConfiguration(
                    schedule: .fixed(Date(timeIntervalSince1970: at / 1000)),
                    attributes: attributes,
                    sound: .named(defaultSound)
                )
                // Save the identifier before scheduling so a subsequent launch can reconcile it.
                entries[id] = entry
                defaults.set(try JSONEncoder().encode(entries), forKey: key)
                do {
                    _ = try await manager.schedule(id: entry.uuid, configuration: configuration)
                    recordAddition(title: title, at: at)
                } catch {
                    entries.removeValue(forKey: id)
                    defaults.set(try JSONEncoder().encode(entries), forKey: key)
                    failed = true
                    continue
                }
            }
            scheduled.append(id)
        }
        return ["state": failed ? "partial" : "ready", "scheduled": scheduled, "cleanupPending": cleanupPending]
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
    private let storageKey = "ShijiCalendarTrackedEvents"
    private let legacyStorageKey = "ShijiCalendarEntries"

    private struct TrackedEvent: Codable {
        let identifier: String
        let externalIdentifier: String?
        var startsAt: Date?
    }

    @objc func sync(_ call: CAPPluginCall) {
        let events = call.getArray("events", JSObject.self) ?? []
        let removed = call.getArray("removed", JSObject.self) ?? []
        let ask = call.getBool("askPermission") ?? false
        Task { @MainActor in
            do {
                var entries = loadEntries()
                let desiredIDs = Set(events.compactMap { $0["id"] as? String })
                var updatedDates = false
                for event in removed {
                    guard let id = event["id"] as? String, let milliseconds = event["startsAt"] as? Double,
                          let tracked = entries[id], tracked.startsAt == nil else { continue }
                    entries[id]?.startsAt = Date(timeIntervalSince1970: milliseconds / 1000)
                    updatedDates = true
                }
                if updatedDates { try saveEntries(entries) }
                let hasPendingRemovals = entries.keys.contains { !desiredIDs.contains($0) }
                var status = EKEventStore.authorizationStatus(for: .event)
                if ask && (!events.isEmpty || hasPendingRemovals) {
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
                    call.resolve(["state": state, "cleanupPending": hasPendingRemovals])
                    return
                }
                let cleanupPending = try updateEvents(events, desiredIDs: desiredIDs, entries: &entries)
                call.resolve(["state": "ready", "cleanupPending": cleanupPending])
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
    private func loadEntries() -> [String: TrackedEvent] {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: storageKey),
           let entries = try? JSONDecoder().decode([String: TrackedEvent].self, from: data) {
            return entries
        }
        return (defaults.dictionary(forKey: legacyStorageKey) as? [String: String] ?? [:])
            .mapValues { TrackedEvent(identifier: $0, externalIdentifier: nil, startsAt: nil) }
    }

    @MainActor
    private func saveEntries(_ entries: [String: TrackedEvent]) throws {
        UserDefaults.standard.set(try JSONEncoder().encode(entries), forKey: storageKey)
    }

    @MainActor
    private func storedEvent(_ tracked: TrackedEvent, marker: URL, startsAt: Date?) -> EKEvent? {
        if let event = store.event(withIdentifier: tracked.identifier), event.url == marker {
            return event
        }
        if let external = tracked.externalIdentifier, !external.isEmpty,
           let event = store.calendarItems(withExternalIdentifier: external)
            .compactMap({ $0 as? EKEvent }).first(where: { $0.url == marker }) {
            return event
        }
        // Older builds only stored the local identifier. Match their exact app URL near the original date.
        guard let date = tracked.startsAt ?? startsAt else { return nil }
        let day: TimeInterval = 86400
        let predicate = store.predicateForEvents(withStart: date.addingTimeInterval(-day),
                                                 end: date.addingTimeInterval(day), calendars: nil)
        return store.events(matching: predicate).filter { $0.url == marker }
            .min { $0.startDate < $1.startDate }
    }

    @MainActor
    private func updateEvents(_ events: [JSObject], desiredIDs: Set<String>,
                              entries: inout [String: TrackedEvent]) throws -> Bool {
        var cleanupPending = false
        for (id, tracked) in entries where !desiredIDs.contains(id) {
            do {
                if let marker = URL(string: "shiji://calendar/" + id),
                   let event = storedEvent(tracked, marker: marker, startsAt: nil) {
                    try store.remove(event, span: .futureEvents)
                }
                entries.removeValue(forKey: id)
                try saveEntries(entries)
            } catch {
                cleanupPending = true
            }
        }

        let frequencies: [String: EKRecurrenceFrequency] = [
            "day": .daily, "week": .weekly, "month": .monthly, "year": .yearly
        ]
        for data in events {
            guard let id = data["id"] as? String, let title = data["title"] as? String,
                  let milliseconds = data["startsAt"] as? Double,
                  let marker = URL(string: "shiji://calendar/" + id) else { continue }
            let start = Date(timeIntervalSince1970: milliseconds / 1000)
            let existing = entries[id].flatMap { storedEvent($0, marker: marker, startsAt: start) }
            guard let calendar = existing?.calendar ?? store.defaultCalendarForNewEvents else {
                throw NSError(domain: "ShijiCalendar", code: 1, userInfo: [
                    NSLocalizedDescriptionKey: "No writable calendar"
                ])
            }
            let end = start.addingTimeInterval(1800)
            let location = data["location"] as? String ?? ""
            let frequency = frequencies[data["repeat"] as? String ?? ""]
            let interval = max(1, data["repeatInterval"] as? Int ?? 1)
            // The synced event must alert at the reminder time (its start). Older
            // builds wrote events with no alarm, so those get updated on next sync.
            let hasStartAlarm = existing?.alarms?.contains { alarm in
                if let absolute = alarm.absoluteDate {
                    return abs(absolute.timeIntervalSince(start)) < 1
                }
                return alarm.relativeOffset == 0
            } ?? false
            if let existing, existing.startDate == start, existing.endDate == end,
               existing.title == title, (existing.location ?? "") == location,
               existing.recurrenceRules?.first?.frequency == frequency,
               frequency == nil || existing.recurrenceRules?.first?.interval == interval,
               hasStartAlarm {
                let tracked = TrackedEvent(identifier: existing.eventIdentifier,
                                           externalIdentifier: existing.calendarItemExternalIdentifier,
                                           startsAt: start)
                if entries[id]?.identifier != tracked.identifier ||
                    entries[id]?.externalIdentifier != tracked.externalIdentifier ||
                    entries[id]?.startsAt != tracked.startsAt {
                    entries[id] = tracked
                    try saveEntries(entries)
                }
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
            // Alert at the event start, i.e. at the reminder time. relativeOffset
            // (not an absolute date) so recurring reminders alert on every occurrence.
            event.alarms = [EKAlarm(relativeOffset: 0)]
            try store.save(event, span: .futureEvents)
            entries[id] = TrackedEvent(identifier: event.eventIdentifier,
                                       externalIdentifier: event.calendarItemExternalIdentifier,
                                       startsAt: start)
            try saveEntries(entries)
        }
        return cleanupPending
    }
}
