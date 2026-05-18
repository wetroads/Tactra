import Foundation

struct CSVExportGenerator {
    let submissions: [Submission]
    let scripts: [Script]
    let recipients: [Recipient]
    let selectedReports: Set<ExportReportView.ReportType>
    let selectedDateRange: ExportReportView.DateRange
    
    func generateCSV() -> String {
        var csvString = "REPORT, CATEGORY, DETAIL, VALUE\n"
        csvString += "\(String(repeating: "-", count: 50))\n"
        
        csvString += "SCRIPT TRACKER EXPORT,\n"
        csvString += "Generated: \(Date().formatted(date: .long, time: .shortened)),\n"
        csvString += "Date Range: \(selectedDateRange.rawValue),\n"
        csvString += "\(String(repeating: "-", count: 50))\n\n"
        
        csvString += "SUMMARY DATA\n"
        csvString += "\(String(repeating: "-", count: 30))\n"
        csvString += "Total Submissions, , ,\(submissions.count)\n"
        csvString += "Total Scripts, , ,\(scripts.count)\n"
        csvString += "Total Recipients, , ,\(recipients.count)\n\n"
        
        for report in selectedReports.sorted(by: { $0.rawValue < $1.rawValue }) {
            csvString += "\n\(report.rawValue.uppercased())\n"
            csvString += "\(String(repeating: "-", count: 30))\n"
            
            switch report {
            case .submissionSummary:
                let statusGroups = Dictionary(grouping: submissions, by: { $0.statusDisplayName })
                for (status, subs) in statusGroups.sorted(by: { $0.value.count > $1.value.count }) {
                    csvString += "Status,\(status),Count,\(subs.count)\n"
                }
                
            case .scriptPerformance:
                for script in scripts {
                    let count = submissions.filter { $0.script?.id == script.id }.count
                    if count > 0 {
                        let successful = submissions.filter {
                            $0.script?.id == script.id &&
                            ($0.status?.lowercased() == "optioned" || $0.status?.lowercased() == "meeting set" || $0.status?.lowercased() == "negotiating" || $0.status?.lowercased() == "call")
                        }.count
                        let rate = count > 0 ? (Double(successful) / Double(count) * 100) : 0
                        csvString += "Script,\(script.title ?? "Untitled"),Submissions,\(count)\n"
                        csvString += "Script,\(script.title ?? "Untitled"),Success Rate,\(String(format: "%.1f%%", rate))\n"
                    }
                }
                
            case .recipientActivity:
                for recipient in recipients {
                    let count = submissions.filter { $0.recipient?.id == recipient.id }.count
                    if count > 0 {
                        csvString += "Recipient,\(recipient.name ?? "Unknown"),Submissions,\(count)\n"
                        if let type = recipient.type {
                            csvString += "Recipient,\(recipient.name ?? "Unknown"),Type,\(type.capitalized)\n"
                        }
                    }
                }
                
            case .timeline:
                let calendar = Calendar.current
                let now = Date()
                let thisMonth = submissions.filter {
                    guard let date = $0.submittedDate else { return false }
                    return calendar.isDate(date, equalTo: now, toGranularity: .month)
                }.count
                csvString += "Timeline,Submissions This Month,Count,\(thisMonth)\n"
                
            case .pipeline:
                let stages = ["submitted", "discussing", "optioned"]
                for stage in stages {
                    let count = submissions.filter { $0.status?.lowercased() == stage }.count
                    csvString += "Pipeline,\(stage.capitalized),Count,\(count)\n"
                }
                
            case .successRate:
                let successful = submissions.filter {
                    $0.status?.lowercased() == "optioned" || $0.status?.lowercased() == "meeting set" || $0.status?.lowercased() == "negotiating" || $0.status?.lowercased() == "call"
                }.count
                let rate = submissions.count > 0 ? (Double(successful) / Double(submissions.count) * 100) : 0
                csvString += "Success Rate,Overall,Rate,\(String(format: "%.1f%%", rate))\n"
                
            case .draftHistory:
                let withDrafts = submissions.filter { ($0.draftNumber ?? 0) > 0 }.count
                csvString += "Draft History,Submissions with Drafts,Count,\(withDrafts)\n"
                
            case .responseTime:
                csvString += "Response Time,Average,Data,See app for details\n"
                
            case .followUpAnalysis:
                let overdue = submissions.filter {
                    guard let date = $0.followUpDate else { return false }
                    return date < Date()
                }.count
                csvString += "Follow-up Analysis,Overdue,Count,\(overdue)\n"

            case .silenceAnalysis:
                let silentCount = recipients.filter { r in
                    let subs = submissions.filter { $0.recipient?.id == r.id }
                    guard !subs.isEmpty else { return false }
                    return !subs.contains { sub in
                        (sub.notes ?? []).contains { $0.noteType == "response" }
                    }
                }.count
                csvString += "Silence Analysis,Recipients Never Responded,Count,\(silentCount)\n"
                csvString += "Silence Analysis,Recipients Have Responded,Count,\(recipients.count - silentCount)\n"

            case .submissionVelocity:
                let cal = Calendar.current; let now = Date()
                let startOfYear = cal.date(from: cal.dateComponents([.year], from: now)) ?? now
                let thisYear = submissions.filter { ($0.submittedDate ?? .distantPast) >= startOfYear }.count
                let last30 = submissions.filter {
                    guard let d = $0.submittedDate else { return false }
                    return d >= (cal.date(byAdding: .day, value: -30, to: now) ?? now)
                }.count
                csvString += "Submission Velocity,This Year,Count,\(thisYear)\n"
                csvString += "Submission Velocity,Last 30 Days,Count,\(last30)\n"
                csvString += "Submission Velocity,All Time,Count,\(submissions.count)\n"

            case .bestTimeToSubmit:
                let monthNames = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]
                let successStatuses = ["optioned","meeting set","negotiating","call","discussing"]
                for month in 1...12 {
                    let subs = submissions.filter {
                        guard let d = $0.submittedDate else { return false }
                        return Calendar.current.component(.month, from: d) == month
                    }
                    let ok = subs.filter { successStatuses.contains($0.status?.lowercased() ?? "") }.count
                    let rate = subs.isEmpty ? 0.0 : Double(ok) / Double(subs.count) * 100
                    csvString += "Best Time to Submit,\(monthNames[month-1]),Submissions,\(subs.count)\n"
                    csvString += "Best Time to Submit,\(monthNames[month-1]),Success Rate,\(String(format: "%.1f%%", rate))\n"
                }

            case .coverageRate:
                let readStages = ["assistant read","coverage done","exec read","discussing","meeting set","negotiating","call","optioned"]
                let read = submissions.filter { readStages.contains($0.status?.lowercased() ?? "") }.count
                let rate = submissions.isEmpty ? 0.0 : Double(read) / Double(submissions.count) * 100
                csvString += "Coverage Rate,Total Submissions,Count,\(submissions.count)\n"
                csvString += "Coverage Rate,Got Read,Count,\(read)\n"
                csvString += "Coverage Rate,Coverage Rate,Percentage,\(String(format: "%.1f%%", rate))\n"
                csvString += "Coverage Rate,Industry Benchmark,Percentage,17.5%\n"
            }
            
            csvString += "\n"
        }
        
        return csvString
    }
}
