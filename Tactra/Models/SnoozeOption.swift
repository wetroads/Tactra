// Tactra/Models/SnoozeOption.swift — 11 Mar 2026 a7
import Foundation

enum SnoozeOption: String, CaseIterable {
    case laterToday = "Later Today"
    case tomorrow = "Tomorrow"
    case nextWeek = "Next Week"
    case custom = "Custom Date"
    case archive = "Archive"
    
    func calculateDate(from now: Date) -> Date {
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: now)
        
        switch self {
        case .laterToday:
            return calendar.date(byAdding: .hour, value: 3, to: now) ?? now
            
        case .tomorrow:
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? now
            var components = calendar.dateComponents([.year, .month, .day], from: tomorrow)
            components.hour = 9
            components.minute = 0
            components.second = 0
            return calendar.date(from: components) ?? tomorrow
            
        case .nextWeek:
            // Find next Monday via arithmetic using local timezone calendar
            // weekday: Sun=1, Mon=2, Tue=3, Wed=4, Thu=5, Fri=6, Sat=7
            var localCalendar = Calendar.current
            localCalendar.timeZone = TimeZone.current
            let todayWeekday = localCalendar.component(.weekday, from: startOfToday)
            let daysUntilMonday = ((9 - todayWeekday) % 7 == 0) ? 7 : (9 - todayWeekday) % 7
            let nextMonday = localCalendar.date(byAdding: .day, value: daysUntilMonday, to: startOfToday) ?? now
            var components = localCalendar.dateComponents([.year, .month, .day], from: nextMonday)
            components.hour = 9
            components.minute = 0
            components.second = 0
            return localCalendar.date(from: components) ?? nextMonday
            
        case .custom:
            return now
            
        case .archive:
            return .distantFuture
        }
    }
    
    var description: String {
        switch self {
        case .laterToday:
            let targetDate = calculateDate(from: Date())
            let formatter = DateFormatter()
            formatter.dateFormat = "h:mm a"
            return "Today at \(formatter.string(from: targetDate))"
        case .tomorrow:
            return "Tomorrow at 9:00 AM"
        case .nextWeek:
            return "Next Monday at 9:00 AM"
        case .custom:
            return "Choose your own date"
        case .archive:
            return "Move to Archive"
        }
    }
}
