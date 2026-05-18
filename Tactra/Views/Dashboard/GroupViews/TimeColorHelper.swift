// Tactra/Views/Dashboard/GroupViews/TimeColorHelper.swift — 04 Apr 2026 a6
import SwiftUI

struct TimeColor {
    let background: Color
    let text: Color

    static func forDate(_ date: Date?) -> TimeColor {
        guard let date else { return TimeColor(background: Color(white: 0.25), text: .white) }
        let now = Date()
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let start = cal.startOfDay(for: date)

        if date <= now {
            return TimeColor(background: .red, text: .white)
        }
        if cal.isDate(start, inSameDayAs: today) {
            return TimeColor(background: .orange, text: .white)
        }
        let tomorrow = cal.date(byAdding: .day, value: 1, to: today)!
        if cal.isDate(start, inSameDayAs: tomorrow) {
            return TimeColor(background: .yellow, text: .black)
        }
        let weekday = cal.component(.weekday, from: today)
        let daysUntilNextMonday = ((9 - weekday) % 7 == 0) ? 7 : (9 - weekday) % 7
        let startOfNextWeek = cal.date(byAdding: .day, value: daysUntilNextMonday, to: today)!
        let startOfWeekAfterNext = cal.date(byAdding: .weekOfYear, value: 1, to: startOfNextWeek)!
        let startOfNextMonth = cal.date(from: cal.dateComponents([.year, .month],
            from: cal.date(byAdding: .month, value: 1, to: today)!))!
        let startOfMonthAfterNext = cal.date(byAdding: .month, value: 1, to: startOfNextMonth)!

        if start < startOfNextWeek      { return TimeColor(background: .scriptBlue,     text: .white) }
        if start < startOfWeekAfterNext { return TimeColor(background: .recipientGreen, text: .white) }
        if start < startOfNextMonth     { return TimeColor(background: .purple,         text: .white) }
        if start < startOfMonthAfterNext { return TimeColor(background: .teal,          text: .white) }
        return TimeColor(background: Color(white: 0.25), text: .white)
    }
}
