// Tactra/Models/DashboardEnums.swift — 03 Apr 2026 a3
import Foundation
import SwiftUI

enum DashboardGroupOption: String, CaseIterable {
    case time = "Time"
    case status = "Status"
    case all = "All"
    case projects = "Projects"
    case recipients = "Recipients"
}

enum DashboardSortOption: String, CaseIterable {
    case followUp = "Follow Up"
    case recipient = "Recipient"
    case project = "Project"
    
    var icon: String {
        switch self {
        case .followUp: return "calendar"
        case .recipient: return "person.2"
        case .project: return "doc.text"
        }
    }
}

enum TimePeriod: String, CaseIterable {
    case overdue = "Overdue"
    case today = "Today"
    case tomorrow = "Tomorrow"
    case thisWeek = "This Week"
    case nextWeek = "Next Week"
    case thisMonth = "This Month"
    case nextMonth = "Next Month"
    case future = "Future"
    
    var description: String { rawValue }
}
