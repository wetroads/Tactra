import Foundation

struct JSONExportGenerator {
    let submissions: [Submission]
    let scripts: [Script]
    let recipients: [Recipient]
    let selectedReports: Set<ExportReportView.ReportType>
    let selectedDateRange: ExportReportView.DateRange
    
    func generateJSON() throws -> Data {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        let formattedDate = formatter.string(from: Date())
        
        var exportData: [String: Any] = [
            "exportDate": formattedDate,
            "dateRange": selectedDateRange.rawValue,
            "selectedReports": selectedReports.map { $0.rawValue },
            "summary": [
                "totalSubmissions": submissions.count,
                "totalScripts": scripts.count,
                "totalRecipients": recipients.count
            ]
        ]
        
        var reportsData: [String: Any] = [:]
        
        if selectedReports.contains(.submissionSummary) {
            let groups = Dictionary(grouping: submissions, by: { $0.statusDisplayName })
            reportsData["submissionSummary"] = groups.mapValues { $0.count }
        }
        
        if selectedReports.contains(.scriptPerformance) {
            var scriptData: [String: Any] = [:]
            for script in scripts {
                let scriptSubs = submissions.filter { $0.script?.id == script.id }
                if !scriptSubs.isEmpty {
                    let successful = scriptSubs.filter {
                        $0.status?.lowercased() == "optioned" || $0.status?.lowercased() == "meeting set" || $0.status?.lowercased() == "negotiating" || $0.status?.lowercased() == "call"
                    }.count
                    scriptData[script.title ?? "Untitled"] = [
                        "submissions": scriptSubs.count,
                        "successful": successful,
                        "successRate": scriptSubs.count > 0 ? (Double(successful) / Double(scriptSubs.count) * 100) : 0
                    ]
                }
            }
            reportsData["scriptPerformance"] = scriptData
        }
        
        exportData["reportsData"] = reportsData
        
        return try JSONSerialization.data(withJSONObject: exportData, options: .prettyPrinted)
    }
}
