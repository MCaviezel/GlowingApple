import AppKit
import Combine
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let state = AppState()
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        state.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateIcon() }
            .store(in: &cancellables)

        state.start()
        updateIcon()
    }

    // MARK: - Status item

    /// Left click toggles. Right click (or ⌃/⌥ click) opens the menu.
    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let wantsMenu = event?.type == .rightMouseUp
            || event?.modifierFlags.contains(.control) == true
            || event?.modifierFlags.contains(.option) == true
        if wantsMenu {
            statusItem.menu = buildMenu()
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            state.toggle()
        }
    }

    private func updateIcon() {
        guard let button = statusItem?.button else { return }
        button.image = Self.icon(glowing: state.glowing, needsSetup: !state.helperOK)
        var tip = "\(state.statusText)\n\(state.scheduleText)\nKlick: umschalten · Rechtsklick: Menü"
        if let error = state.lastError { tip += "\n⚠︎ \(error)" }
        button.toolTip = tip
    }

    static func icon(glowing: Bool?, needsSetup: Bool) -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
        let base = (NSImage(systemSymbolName: "apple.logo", accessibilityDescription: "Apple-Logo")
                    ?? NSImage(systemSymbolName: "lightbulb.fill", accessibilityDescription: nil)!)
            .withSymbolConfiguration(config)!

        if glowing == true {
            base.isTemplate = true
            return base
        }

        // Off / unknown: faded apple with a diagonal slash (or a "?" if setup is missing).
        let size = base.size
        let image = NSImage(size: size, flipped: false) { rect in
            base.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 0.35)
            NSColor.black.setStroke()
            if needsSetup || glowing == nil {
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: NSFont.boldSystemFont(ofSize: rect.height * 0.6),
                    .foregroundColor: NSColor.black,
                ]
                let q = NSAttributedString(string: "?", attributes: attrs)
                let qs = q.size()
                q.draw(at: NSPoint(x: rect.midX - qs.width / 2, y: rect.midY - qs.height / 2))
            } else {
                let path = NSBezierPath()
                path.move(to: NSPoint(x: rect.minX + 1, y: rect.maxY - 1))
                path.line(to: NSPoint(x: rect.maxX - 1, y: rect.minY + 1))
                path.lineWidth = 1.8
                path.lineCapStyle = .round
                path.stroke()
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = glowing == false ? "Apple-Logo aus" : "Apple-Logo Status unbekannt"
        return image
    }

    // MARK: - Menu

    private func buildMenu() -> NSMenu {
        state.refresh()
        let menu = NSMenu()

        menu.addItem(disabled(state.statusText))
        menu.addItem(item(state.glowing == false ? "Apfel einschalten" : "Apfel ausschalten",
                          #selector(toggleClicked)))
        if let error = state.lastError {
            menu.addItem(disabled("⚠︎ \(error)"))
        }

        menu.addItem(.separator())
        let schedule = item("Zeitplan aktiv", #selector(toggleSchedule))
        schedule.state = state.scheduleEnabled ? .on : .off
        menu.addItem(schedule)
        if state.scheduleEnabled {
            menu.addItem(disabled(state.scheduleText))
            if state.override != nil {
                menu.addItem(item("Zurück zum Zeitplan", #selector(resumeSchedule)))
            }
        }
        menu.addItem(item("Zeitplan bearbeiten…", #selector(openSettings), key: ","))

        menu.addItem(.separator())
        menu.addItem(item("Glowing Apple beenden", #selector(quit), key: "q"))
        return menu
    }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
        i.target = self
        return i
    }

    private func disabled(_ title: String) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        i.isEnabled = false
        return i
    }

    @objc private func toggleClicked() { state.toggle() }
    @objc private func toggleSchedule() { state.scheduleEnabled.toggle() }
    @objc private func resumeSchedule() { state.resumeSchedule() }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func openSettings() {
        if settingsWindow == nil {
            let hosting = NSHostingController(rootView: SettingsView().environmentObject(state))
            let window = NSWindow(contentViewController: hosting)
            window.title = "Glowing Apple"
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 600, height: 640))
            window.center()
            settingsWindow = window
        }
        NSApp.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    withExtendedLifetime(delegate) { app.run() }
}
