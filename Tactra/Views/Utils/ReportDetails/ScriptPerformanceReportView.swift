// Tactra/Views/Utils/ReportDetails/ScriptPerformanceReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

struct ScriptPerformanceReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var scripts: [Script]
    @Query private var submissions: [Submission]
    
    @State private var selectedScript: Script?
    @State private var sortBy: SortOption = .submissions
    
    enum SortOption: String, CaseIterable {
        case submissions = "Most Submissions"
        case successRate = "Highest Success Rate"
        case recentlyActive = "Recently Active"
    }
    
    private var scriptPerformanceData: [(script: Script, stats: ScriptStats)] {
        scripts.map { script in
            let scriptSubs = script.submissions ?? []
            let stats = ScriptStats(
                totalSubmissions: scriptSubs.count,
                successful: scriptSubs.filter { $0.status?.lowercased() == "optioned" || $0.status?.lowercased() == "meeting set" || $0.status?.lowercased() == "negotiating" || $0.status?.lowercased() == "call" }.count,
                passed: scriptSubs.filter { $0.status?.lowercased() == "passed" }.count,
                pending: scriptSubs.filter { $0.status?.lowercased() == "submitted" }.count,
                lastSubmission: scriptSubs.sorted { ($0.submittedDate ?? .distantPast) > ($1.submittedDate ?? .distantPast) }.first?.submittedDate,
                recipients: Set(scriptSubs.compactMap { $0.recipient?.id }).count
            )
            return (script, stats)
        }
        .filter { $0.stats.totalSubmissions > 0 }
        .sorted { first, second in
            switch sortBy {
            case .submissions:
                return first.stats.totalSubmissions > second.stats.totalSubmissions
            case .successRate:
                return first.stats.successRate > second.stats.successRate
            case .recentlyActive:
                return (first.stats.lastSubmission ?? .distantPast) > (second.stats.lastSubmission ?? .distantPast)
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // Summary Stats
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Overview")
                            .font(.avenirTitle2)
                            .fontWeight(.bold)
                        
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            StatCard(
                                title: "Active Scripts",
                                value: "\(scriptPerformanceData.count)",
                                icon: "doc.text.fill",
                                color: .scriptBlue
                            )
                            
                            StatCard(
                                title: "Total Submissions",
                                value: "\(scriptPerformanceData.reduce(0) { $0 + $1.stats.totalSubmissions })",
                                icon: "tray.full",
                                color: .dashboardGold
                            )
                            
                            StatCard(
                                title: "Avg Success Rate",
                                value: String(format: "%.0f%%", averageSuccessRate),
                                icon: "chart.line.uptrend.xyaxis",
                                color: .green
                            )
                            
                            StatCard(
                                title: "Avg Recipients",
                                value: String(format: "%.1f", averageRecipients),
                                icon: "person.2",
                                color: .recipientGreen
                            )
                        }
                    }
                    .padding(.horizontal)
                    
                    // Format Breakdown
                    VStack(alignment: .leading, spacing: 16) {
                        Text("By Format")
                            .font(.avenirTitle2)
                            .fontWeight(.bold)
                        
                        let formatStats = formatBreakdown
                        
                        ForEach(formatStats, id: \.format) { item in
                            HStack {
                                Text(item.format)
                                    .font(.avenirHeadline)
                                    .foregroundColor(item.color)
                                
                                Spacer()
                                
                                Text("\(item.count)")
                                    .font(.avenirHeadline)
                                
                                Text(String(format: "(%.0f%%)", item.percentage))
                                    .font(.avenirCaption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            ProgressView(value: item.percentage / 100)
                                .tint(item.color)
                        }
                    }
                    .padding(.horizontal)
                    
                    // Sort Picker
                    HStack {
                        Text("Sort by:")
                            .font(.avenirHeadline)
                        
                        Picker("Sort", selection: $sortBy) {
                            ForEach(SortOption.allCases, id: \.self) { option in
                                Text(option.rawValue).tag(option)
                            }
                        }
                        .pickerStyle(.menu)
                        
                        Spacer()
                    }
                    .padding(.horizontal)
                    
                    // Script List
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(scriptPerformanceData, id: \.script.id) { item in
                            Button {
                                selectedScript = item.script
                            } label: {
                                ScriptPerformanceRow(
                                    script: item.script,
                                    stats: item.stats
                                )
                            }
                            .buttonStyle(.plain)
                            
                            if item.script.id != scriptPerformanceData.last?.script.id {
                                Divider()
                                    .padding(.horizontal)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Script Performance")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.font(.avenirBody)
                }
                #else
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.font(.avenirBody)
                }
                #endif
            }
            .navigationDestination(item: $selectedScript) { script in
                ScriptDetailReportView(script: script)
            }
        }
    }
    
    private var averageSuccessRate: Double {
        let total = scriptPerformanceData.reduce(0) { $0 + $1.stats.successRate }
        return scriptPerformanceData.count > 0 ? total / Double(scriptPerformanceData.count) : 0
    }
    
    private var averageRecipients: Double {
        let total = scriptPerformanceData.reduce(0) { $0 + Double($1.stats.recipients) }
        return scriptPerformanceData.count > 0 ? total / Double(scriptPerformanceData.count) : 0
    }
    
    private var formatBreakdown: [(format: String, count: Int, percentage: Double, color: Color)] {
        let formats = ["Feature", "TV", "Short", "Query"]
        let colors: [Color] = [.blue, .green, .orange, .purple]
        let total = Double(scriptPerformanceData.count)
        
        return formats.enumerated().map { index, format in
            let count = scriptPerformanceData.filter { $0.script.format == format }.count
            let percentage = total > 0 ? (Double(count) / total * 100) : 0
            return (format, count, percentage, colors[index])
        }
    }
}

struct ScriptStats {
    let totalSubmissions: Int
    let successful: Int
    let passed: Int
    let pending: Int
    let lastSubmission: Date?
    let recipients: Int
    
    var successRate: Double {
        totalSubmissions > 0 ? (Double(successful) / Double(totalSubmissions) * 100) : 0
    }
    
    var passRate: Double {
        totalSubmissions > 0 ? (Double(passed) / Double(totalSubmissions) * 100) : 0
    }
    
    var pendingRate: Double {
        totalSubmissions > 0 ? (Double(pending) / Double(totalSubmissions) * 100) : 0
    }
}

struct ScriptPerformanceRow: View {
    let script: Script
    let stats: ScriptStats
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(script.title ?? "Untitled")
                    .font(.avenirHeadline)
                    .foregroundColor(.scriptBlue)
                
                Spacer()
                
                Text(script.format ?? "Unknown")
                    .font(.avenirCaption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.1))
                    .cornerRadius(4)
            }
            
            // Stats Row
            HStack(spacing: 16) {
                // Submissions
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(stats.totalSubmissions)")
                        .font(.avenirHeadline)
                    Text("Submissions")
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                }
                
                Divider()
                    .frame(height: 20)
                
                // Success Rate
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(format: "%.0f%%", stats.successRate))
                        .font(.avenirHeadline)
                        .foregroundColor(stats.successRate > 50 ? .green : .orange)
                    Text("Success")
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                }
                
                Divider()
                    .frame(height: 20)
                
                // Recipients
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(stats.recipients)")
                        .font(.avenirHeadline)
                    Text("Recipients")
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                if let lastDate = stats.lastSubmission {
                    Text(lastDate, format: .dateTime.month().day())
                        .font(.avenirCaption2)
                        .foregroundStyle(.tertiary)
                }
            }
            
            // Progress bars
            VStack(spacing: 4) {
                // Success bar
                HStack {
                    Text("Success")
                        .font(.avenirCaption2)
                        .frame(width: 60, alignment: .leading)
                    
                    ProgressView(value: stats.successRate / 100)
                        .tint(.green)
                    
                    Text(String(format: "%.0f%%", stats.successRate))
                        .font(.avenirCaption2)
                        .frame(width: 40, alignment: .trailing)
                }
                
                // Passed bar
                HStack {
                    Text("Passed")
                        .font(.avenirCaption2)
                        .frame(width: 60, alignment: .leading)
                    
                    ProgressView(value: stats.passRate / 100)
                        .tint(.red)
                    
                    Text(String(format: "%.0f%%", stats.passRate))
                        .font(.avenirCaption2)
                        .frame(width: 40, alignment: .trailing)
                }
                
                // Pending bar
                HStack {
                    Text("Pending")
                        .font(.avenirCaption2)
                        .frame(width: 60, alignment: .leading)
                    
                    ProgressView(value: stats.pendingRate / 100)
                        .tint(.blue)
                    
                    Text(String(format: "%.0f%%", stats.pendingRate))
                        .font(.avenirCaption2)
                        .frame(width: 40, alignment: .trailing)
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(12)
    }
}

struct ScriptDetailReportView: View {
    let script: Script
    @Environment(\.dismiss) private var dismiss
    
    private var submissions: [Submission] {
        script.submissions ?? []
    }
    
    private var submissionsByRecipient: [(String, Int)] {
        let grouped = Dictionary(grouping: submissions, by: { $0.recipient?.name ?? "Unknown" })
        return grouped.map { ($0.key, $0.value.count) }.sorted { $0.1 > $1.1 }
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section("Script Info") {
                    LabeledContent("Title", value: script.title ?? "Untitled")
                    LabeledContent("Format", value: script.format ?? "Unknown")
                    LabeledContent("Created", value: script.createdAt?.formatted(date: .abbreviated, time: .omitted) ?? "Unknown")
                }
                
                Section("Performance") {
                    LabeledContent("Total Submissions", value: "\(submissions.count)")
                    LabeledContent("Unique Recipients", value: "\(Set(submissions.compactMap { $0.recipient?.id }).count)")
                    
                    let successful = submissions.filter { $0.status?.lowercased() == "optioned" || $0.status?.lowercased() == "meeting set" || $0.status?.lowercased() == "negotiating" || $0.status?.lowercased() == "call" }.count
                    let successRate = submissions.count > 0 ? (Double(successful) / Double(submissions.count) * 100) : 0
                    
                    HStack {
                        Text("Success Rate")
                        Spacer()
                        Text(String(format: "%.1f%%", successRate))
                            .foregroundColor(successRate > 50 ? .green : .orange)
                    }
                }
                
                Section("Submissions by Recipient") {
                    ForEach(submissionsByRecipient, id: \.0) { name, count in
                        HStack {
                            Text(name)
                            Spacer()
                            Text("\(count)")
                                .foregroundColor(.scriptBlue)
                        }
                    }
                }
                
                Section("Recent Activity") {
                    ForEach(submissions.sorted { ($0.submittedDate ?? .distantPast) > ($1.submittedDate ?? .distantPast) }.prefix(10)) { submission in
                        VStack(alignment: .leading) {
                            Text(submission.recipient?.name ?? "Unknown")
                                .font(.avenirSubheadline)
                            HStack {
                                Text(submission.statusDisplayName)
                                    .font(.avenirCaption2)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 2)
                                    .background(submission.statusColor.opacity(0.2))
                                    .foregroundStyle(submission.statusColor)
                                    .cornerRadius(2)
                                
                                Spacer()
                                
                                if let date = submission.submittedDate {
                                    Text(date, format: .dateTime.month().day())
                                        .font(.avenirCaption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(script.title ?? "Script Details")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif

        }
    }
}
