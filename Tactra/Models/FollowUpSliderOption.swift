// Tactra/Models/FollowUpSliderOption.swift — 16 Mar 2026 10:00 AEDT a1
import Foundation

// MARK: - Follow-up slider option

enum FollowUpSliderOption: Equatable {
    case overdue
    case today       // now + 3 hours
    case tomorrow    // next day 9am
    case days(Int)   // n days from today at 9am (2...66)

    var label: String {
        switch self {
        case .overdue:      return "Overdue"
        case .today:        return "Today"
        case .tomorrow:     return "Tomorrow"
        case .days(let n):  return "\(n) days"
        }
    }

    var date: Date {
        let cal = Calendar.current
        let now = Date()
        switch self {
        case .overdue:
            return now
        case .today:
            return now.addingTimeInterval(3 * 60 * 60)
        case .tomorrow:
            let tomorrow = cal.date(byAdding: .day, value: 1, to: now) ?? now
            return cal.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow) ?? tomorrow
        case .days(let n):
            let target = cal.date(byAdding: .day, value: n, to: now) ?? now
            return cal.date(bySettingHour: 9, minute: 0, second: 0, of: target) ?? target
        }
    }

    /// How many days from today (used for saving followUpDays on the model)
    var daysValue: Int? {
        switch self {
        case .overdue:      return nil
        case .today:        return 0
        case .tomorrow:     return 1
        case .days(let n):  return n
        }
    }

    var isOverdue: Bool { self == .overdue }
}

// MARK: - Slider steps array (shared between Add and Edit)

extension FollowUpSliderOption {
    /// All slider positions in order: overdue, today, tomorrow, 2...66 days
    static let allSteps: [FollowUpSliderOption] = {
        var steps: [FollowUpSliderOption] = [.overdue, .today, .tomorrow]
        steps += (2...66).map { .days($0) }
        return steps
    }()

    static var stepCount: Int { allSteps.count }

    static func option(at index: Int) -> FollowUpSliderOption {
        allSteps[max(0, min(index, allSteps.count - 1))]
    }

    /// Find the best matching index for an existing followUpDate
    static func index(for date: Date?) -> Int {
        guard let date else { return defaultIndex }
        let cal = Calendar.current
        let now = Date()
        if date <= now { return 0 } // overdue
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: now), to: cal.startOfDay(for: date)).day ?? 30
        switch days {
        case 0: return 1  // today
        case 1: return 2  // tomorrow
        default:
            let clamped = max(2, min(66, days))
            return clamped + 1 // offset by 2 (overdue + today slots)
        }
    }

    static let defaultIndex: Int = 32 // ~30 days
}
