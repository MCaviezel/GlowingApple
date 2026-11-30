import AppKit
import Combine
import ServiceManagement

@MainActor
final class AppState: ObservableObject {
    /// nil = unknown (not read yet or no permission)
    @Published private(set) var glowing: Bool?
    @Published private(set) var helperOK = true
    @Published private(set) var lastError: String?

    @Published var rules: [ScheduleRule] {
        didSet { save(); evaluate() }
    }
    @Published var scheduleEnabled: Bool {
        didSet { save(); if !scheduleEnabled { override = nil }; evaluate() }
    }
    @Published var defaultGlow: Bool {
        didSet { save(); evaluate() }
    }

    /// A manual click while the schedule is active. It holds until the schedule's
    /// own target changes (e.g. the work window ends), then the schedule takes over again.
    struct Override: Equatable {
        let glow: Bool
        let scheduleTargetWhenSet: Bool
    }
    @Published private(set) var override: Override?

    private var timer: Timer?
    private let store = UserDefaults.standard

    init() {
        if let data = store.data(forKey: "rules"),
           let saved = try? JSONDecoder().decode([ScheduleRule].self, from: data) {
            rules = saved
        } else {
            rules = [.example]
        }
        scheduleEnabled = store.object(forKey: "scheduleEnabled") as? Bool ?? false
        defaultGlow = store.object(forKey: "defaultGlow") as? Bool ?? true
    }

    func start() {
        refresh()
        evaluate()

        let t = Timer(timeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.evaluate() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t

        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.refresh(); self?.evaluate() }
        }
        for name in [Notification.Name.NSSystemClockDidChange, .NSCalendarDayChanged, .NSSystemTimeZoneDidChange] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.evaluate() }
            }
        }
    }

    // MARK: - Actions

    func refresh() {
        handle(LogoController.readGlowing())
    }

    func toggle() {
        guard let current = glowing else {
            refresh()
            if let current = glowing { applyManual(!current) }
            return
        }
        applyManual(!current)
    }

    func setManually(_ glow: Bool) {
        applyManual(glow)
    }

    func resumeSchedule() {
        override = nil
        evaluate()
    }

    private func applyManual(_ glow: Bool) {
        set(glow)
        if scheduleEnabled {
            let target = scheduleDecision.glow
            override = (glow == target) ? nil : Override(glow: glow, scheduleTargetWhenSet: target)
        }
    }

    private func set(_ glow: Bool) {
        handle(LogoController.setGlowing(glow))
    }

    private func handle(_ result: Result<Bool, LogoController.Failure>) {
        switch result {
        case .success(let g):
            glowing = g
            helperOK = true
            lastError = nil
        case .failure(let f):
            if case .notAuthorized = f { helperOK = false; glowing = nil }
            lastError = f.message
        }
    }

    // MARK: - Schedule

    var scheduleDecision: ScheduleDecision {
        evaluateSchedule(rules: rules, defaultGlow: defaultGlow, at: Date())
    }

    func evaluate() {
        guard scheduleEnabled, helperOK else { return }
        let target = scheduleDecision.glow
        if let o = override {
            if o.scheduleTargetWhenSet != target {
                override = nil // schedule moved on → follow it again
            } else {
                if glowing != o.glow { set(o.glow) }
                return
            }
        }
        if glowing != target { set(target) }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(rules) { store.set(data, forKey: "rules") }
        store.set(scheduleEnabled, forKey: "scheduleEnabled")
        store.set(defaultGlow, forKey: "defaultGlow")
    }

    // MARK: - Texts

    var statusText: String {
        switch glowing {
        case .some(true): return "Apfel leuchtet"
        case .some(false): return "Apfel ist aus"
        case .none: return "Status unbekannt"
        }
    }

    var scheduleText: String {
        guard scheduleEnabled else { return "Zeitplan inaktiv" }
        let d = scheduleDecision
        let base = "Zeitplan: \(d.glow ? "leuchtet" : "aus") (\(d.source))"
        return override == nil ? base : base + " – manuell übersteuert"
    }

    // MARK: - Launch at login

    var launchAtLogin: Bool {
        SMAppService.mainApp.status == .enabled
    }

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            lastError = nil
        } catch {
            lastError = "Autostart: \(error.localizedDescription)"
        }
        objectWillChange.send()
    }
}
