import Foundation

/// A time window on selected weekdays in which the logo should glow or be off.
struct ScheduleRule: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var enabled: Bool = true
    /// Calendar weekdays: 1 = Sunday … 7 = Saturday.
    var weekdays: Set<Int>
    /// Minutes since midnight.
    var startMinutes: Int
    var endMinutes: Int
    var glow: Bool

    /// If end <= start the window runs past midnight (it belongs to the day it starts).
    /// start == end means the whole day.
    func contains(weekday: Int, previousWeekday: Int, minutes: Int) -> Bool {
        guard enabled else { return false }
        if startMinutes < endMinutes {
            return weekdays.contains(weekday) && minutes >= startMinutes && minutes < endMinutes
        } else if startMinutes > endMinutes {
            return (weekdays.contains(weekday) && minutes >= startMinutes)
                || (weekdays.contains(previousWeekday) && minutes < endMinutes)
        } else {
            return weekdays.contains(weekday)
        }
    }

    static let example = ScheduleRule(
        name: "Arbeit",
        weekdays: [2, 3, 4, 5, 6],          // Mo–Fr
        startMinutes: 8 * 60,
        endMinutes: 17 * 60 + 30,
        glow: false
    )
}

enum Weekdays {
    /// Display order Monday first, with German short labels.
    static let ordered: [(value: Int, label: String)] = [
        (2, "Mo"), (3, "Di"), (4, "Mi"), (5, "Do"), (6, "Fr"), (7, "Sa"), (1, "So"),
    ]
}

struct ScheduleDecision: Equatable {
    let glow: Bool
    let source: String // rule name or "Standard"
}

func evaluateSchedule(rules: [ScheduleRule], defaultGlow: Bool, at date: Date,
                      calendar: Calendar = .current) -> ScheduleDecision {
    let weekday = calendar.component(.weekday, from: date)
    let previous = weekday == 1 ? 7 : weekday - 1
    let c = calendar.dateComponents([.hour, .minute], from: date)
    let minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0)

    var decision = ScheduleDecision(glow: defaultGlow, source: "Standard")
    // Later rules win when windows overlap.
    for rule in rules where rule.contains(weekday: weekday, previousWeekday: previous, minutes: minutes) {
        decision = ScheduleDecision(glow: rule.glow, source: rule.name.isEmpty ? "Zeitfenster" : rule.name)
    }
    return decision
}

func formatMinutes(_ m: Int) -> String {
    String(format: "%02d:%02d", m / 60, m % 60)
}
