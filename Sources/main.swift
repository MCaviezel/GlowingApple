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

    /// Self-drawn template icon: an open laptop seen from behind with a round
    /// emblem on the lid. Filled emblem = glowing, hollow = off, "?" = unknown.
    static func icon(glowing: Bool?, needsSetup: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 20, height: 16), flipped: false) { _ in
            NSColor.black.set()
            let dim = glowing == true ? 1.0 : 0.55

            // Lid (outline)
            let lid = NSBezierPath(roundedRect: NSRect(x: 3.5, y: 4.5, width: 13, height: 10), xRadius: 1.8, yRadius: 1.8)
            lid.lineWidth = 1.4
            NSColor.black.withAlphaComponent(dim).setStroke()
            lid.stroke()

            // Base
            let base = NSBezierPath(roundedRect: NSRect(x: 1, y: 1.2, width: 18, height: 1.8), xRadius: 0.9, yRadius: 0.9)
            NSColor.black.withAlphaComponent(dim).setFill()
            base.fill()

            // Emblem
            let center = NSPoint(x: 10, y: 9.5)
            let r: CGFloat = 2.7
            let disc = NSBezierPath(ovalIn: NSRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r))
            if needsSetup || glowing == nil {
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: NSFont.boldSystemFont(ofSize: 8),
                    .foregroundColor: NSColor.black,
                ]
                let q = NSAttributedString(string: "?", attributes: attrs)
                let qs = q.size()
                q.draw(at: NSPoint(x: center.x - qs.width / 2, y: center.y - qs.height / 2))
            } else if glowing == true {
                NSColor.black.setFill()
                disc.fill()
            } else {
                disc.lineWidth = 1.1
                NSColor.black.setStroke()
                disc.stroke()
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = switch glowing {
        case .some(true): "Logo leuchtet"
        case .some(false): "Logo aus"
        case .none: "Logo-Status unbekannt"
        }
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
