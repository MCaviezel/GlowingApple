import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        Form {
            Section("Status") {
                HStack {
                    Text(state.statusText)
                    Spacer()
                    Button(state.glowing == false ? "Einschalten" : "Ausschalten") { state.toggle() }
                }
                Text(state.scheduleText).foregroundStyle(.secondary)
                if let error = state.lastError {
                    Text(error).foregroundStyle(.red)
                }
            }

            Section("Allgemein") {
                Toggle("Zeitplan aktiv", isOn: $state.scheduleEnabled)
                Picker("Ausserhalb der Zeitfenster", selection: $state.defaultGlow) {
                    Text("Apfel leuchtet").tag(true)
                    Text("Apfel aus").tag(false)
                }
                Toggle("Beim Anmelden starten", isOn: Binding(
                    get: { state.launchAtLogin },
                    set: { state.setLaunchAtLogin($0) }
                ))
            }

            Section {
                ForEach($state.rules) { $rule in
                    RuleRow(rule: $rule) {
                        state.rules.removeAll { $0.id == rule.id }
                    }
                }
                Button {
                    state.rules.append(ScheduleRule(name: "Neues Zeitfenster",
                                                    weekdays: [2, 3, 4, 5, 6],
                                                    startMinutes: 8 * 60, endMinutes: 17 * 60,
                                                    glow: false))
                } label: {
                    Label("Zeitfenster hinzufügen", systemImage: "plus")
                }
            } header: {
                Text("Zeitfenster")
            } footer: {
                Text("Überschneiden sich Fenster, gilt das weiter unten stehende. Liegt „Bis“ vor „Von“, läuft das Fenster über Mitternacht. Ein Klick in der Menüleiste übersteuert den Zeitplan bis zum nächsten Wechsel.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 560, minHeight: 600)
        .onAppear { state.refresh() }
    }
}

struct RuleRow: View {
    @Binding var rule: ScheduleRule
    var onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Toggle("", isOn: $rule.enabled).labelsHidden()
                TextField("Name", text: $rule.name)
                Picker("", selection: $rule.glow) {
                    Text("Apfel leuchtet").tag(true)
                    Text("Apfel aus").tag(false)
                }
                .labelsHidden()
                .frame(width: 140)
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .help("Zeitfenster löschen")
            }
            HStack(spacing: 4) {
                ForEach(Weekdays.ordered, id: \.value) { day in
                    Toggle(day.label, isOn: Binding(
                        get: { rule.weekdays.contains(day.value) },
                        set: { on in
                            if on { rule.weekdays.insert(day.value) } else { rule.weekdays.remove(day.value) }
                        }
                    ))
                    .toggleStyle(.button)
                }
                Spacer()
                DatePicker("Von", selection: timeBinding(\.startMinutes), displayedComponents: .hourAndMinute)
                DatePicker("Bis", selection: timeBinding(\.endMinutes), displayedComponents: .hourAndMinute)
            }
        }
        .opacity(rule.enabled ? 1 : 0.5)
        .padding(.vertical, 4)
    }

    private func timeBinding(_ keyPath: WritableKeyPath<ScheduleRule, Int>) -> Binding<Date> {
        Binding(
            get: {
                let m = rule[keyPath: keyPath]
                return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                rule[keyPath: keyPath] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            }
        )
    }
}
