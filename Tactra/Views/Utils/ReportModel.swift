import SwiftUI
import SwiftData

struct Report: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let icon: String
    let color: Color
    let type: ReportType

    enum ReportType: String, CaseIterable {
        case submissionSummary  = "Submission Summary"
        case scriptPerformance  = "Script Performance"
        case recipientActivity  = "Recipient Activity"
        case timeline           = "Submission Timeline"
        case pipeline           = "Pipeline Analysis"
        case successRate        = "Success Rate"
        case responseTime       = "Response Time"
        case followUpAnalysis   = "Follow-up Analysis"
        case silenceAnalysis    = "Silence Analysis"
        case submissionVelocity = "Submission Velocity"
        case bestTimeToSubmit   = "Best Time to Submit"
        case coverageRate       = "Coverage Rate"
        case draftHistory       = "Draft History"
        case export             = "Export Data"

        var systemImage: String {
            switch self {
            case .submissionSummary:  return "tray.full"
            case .scriptPerformance:  return "doc.text.fill"
            case .recipientActivity:  return "person.2.fill"
            case .timeline:           return "calendar"
            case .pipeline:           return "arrow.triangle.branch"
            case .successRate:        return "chart.line.uptrend.xyaxis"
            case .responseTime:       return "clock"
            case .followUpAnalysis:   return "bell.fill"
            case .silenceAnalysis:    return "speaker.slash.fill"
            case .submissionVelocity: return "speedometer"
            case .bestTimeToSubmit:   return "calendar.badge.checkmark"
            case .coverageRate:       return "eye.fill"
            case .draftHistory:       return "doc.badge.clock"
            case .export:             return "square.and.arrow.up.fill"
            }
        }

        var color: Color {
            switch self {
            case .submissionSummary:  return .dashboardGold
            case .scriptPerformance:  return .scriptBlue
            case .recipientActivity:  return .recipientGreen
            case .timeline:           return .orange
            case .pipeline:           return .purple
            case .successRate:        return .green
            case .responseTime:       return .indigo
            case .followUpAnalysis:   return .red
            case .silenceAnalysis:    return .gray
            case .submissionVelocity: return .blue
            case .bestTimeToSubmit:   return .teal
            case .coverageRate:       return .cyan
            case .draftHistory:       return .brown
            case .export:             return .secondary
            }
        }

        var description: String {
            switch self {
            case .submissionSummary:
                return "Overview of all submissions by status and method"
            case .scriptPerformance:
                return "Success rates and activity for each script"
            case .recipientActivity:
                return "Most active recipients and response rates"
            case .timeline:
                return "Submissions over time and upcoming deadlines"
            case .pipeline:
                return "Conversion rates through the submission pipeline"
            case .successRate:
                return "Optioned vs passed analysis by various factors"
            case .responseTime:
                return "Actual response times based on logged responses"
            case .followUpAnalysis:
                return "Overdue submissions and follow-up patterns"
            case .silenceAnalysis:
                return "Recipients who have never responded — reconsider targeting"
            case .submissionVelocity:
                return "Are you submitting more or less than before?"
            case .bestTimeToSubmit:
                return "Which months generate the most positive outcomes"
            case .coverageRate:
                return "What % of submissions get read — vs industry average"
            case .draftHistory:
                return "Revision patterns and draft statistics"
            case .export:
                return "Export reports as PDF, CSV, or JSON"
            }
        }
    }
}

extension Report {
    static var all: [Report] {
        ReportType.allCases.map { type in
            Report(title: type.rawValue, description: type.description, icon: type.systemImage, color: type.color, type: type)
        }
    }
}
