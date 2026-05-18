// Tactra/Views/Utils/ReportDetails/DraftHistoryReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

struct DraftHistoryReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]
    @Query private var scripts: [Script]
    
    @State private var selectedScript: Script?
    @State private var viewMode: ViewMode = .overview
    @State private var selectedTimeframe: Timeframe = .allTime
    
    enum ViewMode: String, CaseIterable {
        case overview = "Overview"
        case byScript = "By Script"
        case details = "Details"
    }
    
    enum Timeframe: String, CaseIterable {
        case allTime = "All Time"
        case thisYear = "This Year"
        case last90Days = "Last 90 Days"
    }
    
    private var filteredSubmissions: [Submission] {
        let calendar = Calendar.current
        let now = Date()
        
        switch selectedTimeframe {
        case .allTime:
            return submissions
        case .thisYear:
            let startOfYear = calendar.date(from: calendar.dateComponents([.year], from: now)) ?? now
            return submissions.filter { ($0.submittedDate ?? .distantPast) >= startOfYear }
        case .last90Days:
            let cutoff = calendar.date(byAdding: .day, value: -90, to: now) ?? now
            return submissions.filter { ($0.submittedDate ?? .distantPast) >= cutoff }
        }
    }
    
    private var submissionsWithDrafts: [Submission] {
        filteredSubmissions.filter { ($0.draftNumber ?? 0) > 0 }
    }
    
    private var draftStats: DraftStats {
        let all = filteredSubmissions
        let withDrafts = submissionsWithDrafts
        
        let draftNumbers = withDrafts.compactMap { $0.draftNumber }
        let avgDraftNumber = draftNumbers.isEmpty ? 0 : Double(draftNumbers.reduce(0, +)) / Double(draftNumbers.count)
        
        let withDraftDates = withDrafts.filter { $0.draftDate != nil }
        let avgDaysBetweenDrafts = calculateAvgDaysBetweenDrafts()
        
        return DraftStats(
            totalSubmissions: all.count,
            submissionsWithDrafts: withDrafts.count,
            totalDraftsSubmitted: draftNumbers.reduce(0, +),
            averageDraftNumber: avgDraftNumber,
            submissionsWithDraftDates: withDraftDates.count,
            averageDaysBetweenDrafts: avgDaysBetweenDrafts,
            mostRevisedScript: findMostRevisedScript(),
            scriptWithMostDrafts: findScriptWithMostDrafts()
        )
    }
    
    private var draftDistribution: [(number: Int, count: Int)] {
        let draftNumbers = submissionsWithDrafts.compactMap { $0.draftNumber }
        let grouped = Dictionary(grouping: draftNumbers, by: { $0 })
        return grouped.map { ($0.key, $0.value.count) }.sorted { $0.0 < $1.0 }
    }
    
    private var scriptDraftData: [(script: Script, stats: ScriptDraftStats)] {
        scripts.map { script in
            let scriptSubs = script.submissions ?? []
            let withDrafts = scriptSubs.filter { ($0.draftNumber ?? 0) > 0 }
            let draftNumbers = withDrafts.compactMap { $0.draftNumber }
            
            return (script, ScriptDraftStats(
                totalSubmissions: scriptSubs.count,
                submissionsWithDrafts: withDrafts.count,
                totalDrafts: draftNumbers.reduce(0, +),
                averageDraftNumber: draftNumbers.isEmpty ? 0 : Double(draftNumbers.reduce(0, +)) / Double(draftNumbers.count),
                latestDraftDate: withDrafts.compactMap { $0.draftDate }.max()
            ))
        }.filter { $0.stats.submissionsWithDrafts > 0 }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // Controls
                    VStack(spacing: 12) {
                        Picker("View Mode", selection: $viewMode) {
                            ForEach(ViewMode.allCases, id: \.self) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        
                        Picker("Timeframe", selection: $selectedTimeframe) {
                            ForEach(Timeframe.allCases, id: \.self) { timeframe in
                                Text(timeframe.rawValue).tag(timeframe)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(.horizontal)
                    
                    if submissionsWithDrafts.isEmpty {
                        // Empty state
                        VStack(spacing: 20) {
                            Image(systemName: "doc.badge.clock")
                                .font(.system(size: 60))
                                .foregroundStyle(.secondary)
                            
                            Text("No Draft History")
                                .font(.avenirTitle2)
                                .bold()
                            
                            Text("Submissions with draft numbers will appear here")
                                .font(.avenirBody)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 60)
                    } else {
                        switch viewMode {
                        case .overview:
                            overviewView
                        case .byScript:
                            byScriptView
                        case .details:
                            detailsView
                        }
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Draft History")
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
                ScriptDraftDetailView(script: script)
            }
        }
    }
    
    private var overviewView: some View {
        Group {
            // Summary Cards
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatCard(
                    title: "With Drafts",
                    value: "\(draftStats.submissionsWithDrafts)",
                    icon: "doc.badge.clock",
                    color: .blue
                )
                
                StatCard(
                    title: "Total Drafts",
                    value: "\(draftStats.totalDraftsSubmitted)",
                    icon: "number",
                    color: .dashboardGold
                )
                
                StatCard(
                    title: "Avg Draft #",
                    value: String(format: "%.1f", draftStats.averageDraftNumber),
                    icon: "chart.line.uptrend.xyaxis",
                    color: .green
                )
                
                StatCard(
                    title: "With Dates",
                    value: "\(draftStats.submissionsWithDraftDates)",
                    icon: "calendar",
                    color: .orange
                )
            }
            .padding(.horizontal)
            
            // Draft Distribution Chart
            VStack(alignment: .leading, spacing: 16) {
                Text("Draft Distribution")
                    .font(.avenirTitle2)
                    .fontWeight(.bold)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    let maxCount = draftDistribution.map { $0.count }.max() ?? 1
                    HStack(alignment: .bottom, spacing: 12) {
                        ForEach(draftDistribution, id: \.number) { item in
                            VStack {
                                Text("\(item.count)")
                                    .font(.avenirCaption)
                                    .fontWeight(.bold)
                                
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.blue)
                                    .frame(width: 30, height: CGFloat(item.count) / CGFloat(maxCount) * 100)
                                
                                Text("v\(item.number)")
                                    .font(.avenirCaption2)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .frame(height: 150)
            }
            .padding(.horizontal)
            
            // Key Insights
            VStack(alignment: .leading, spacing: 16) {
                Text("Key Insights")
                    .font(.avenirTitle2)
                    .fontWeight(.bold)
                
                InsightRow(
                    icon: "crown.fill",
                    iconColor: .yellow,
                    title: "Most Revised Script",
                    value: draftStats.mostRevisedScript ?? "None"
                )
                
                InsightRow(
                    icon: "doc.text.fill",
                    iconColor: .scriptBlue,
                    title: "Script with Most Drafts",
                    value: draftStats.scriptWithMostDrafts ?? "None"
                )
                
                if let avgDays = draftStats.averageDaysBetweenDrafts {
                    InsightRow(
                        icon: "clock.fill",
                        iconColor: .orange,
                        title: "Avg Days Between Drafts",
                        value: String(format: "%.0f days", avgDays)
                    )
                }
            }
            .padding(.horizontal)
            
            // Revision Patterns
            VStack(alignment: .leading, spacing: 16) {
                Text("Revision Patterns")
                    .font(.avenirTitle2)
                    .fontWeight(.bold)
                
                let patterns = analyzeRevisionPatterns()
                
                ForEach(patterns) { pattern in
                    DraftPatternRow(pattern: pattern)
                }
            }
            .padding(.horizontal)
        }
    }
    
    private var byScriptView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Script Draft Analysis")
                .font(.avenirTitle2)
                .fontWeight(.bold)
                .padding(.horizontal)
            
            ForEach(scriptDraftData, id: \.script.id) { item in
                Button {
                    selectedScript = item.script
                } label: {
                    ScriptDraftRow(
                        script: item.script,
                        stats: item.stats
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
                
                if item.script.id != scriptDraftData.last?.script.id {
                    Divider()
                        .padding(.horizontal)
                }
            }
        }
    }
    
    private var detailsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("All Draft Submissions")
                .font(.avenirTitle2)
                .fontWeight(.bold)
                .padding(.horizontal)
            
            ForEach(submissionsWithDrafts.sorted {
                ($0.draftNumber ?? 0) > ($1.draftNumber ?? 0)
            }) { submission in
                DraftSubmissionRow(submission: submission)
                    .padding(.horizontal)
                
                if submission.id != submissionsWithDrafts.last?.id {
                    Divider()
                        .padding(.horizontal)
                }
            }
        }
    }
    
    private func calculateAvgDaysBetweenDrafts() -> Double? {
        let withDates = submissionsWithDrafts.filter { $0.draftDate != nil && $0.submittedDate != nil }
        guard withDates.count > 1 else { return nil }
        
        var totalDays = 0
        var pairs = 0
        
        for i in 0..<withDates.count - 1 {
            for j in i+1..<withDates.count {
                if let date1 = withDates[i].draftDate,
                   let date2 = withDates[j].draftDate {
                    // Removed unused sub1 and sub2 variables
                    
                    let days = abs(Calendar.current.dateComponents([.day], from: date1, to: date2).day ?? 0)
                    totalDays += days
                    pairs += 1
                }
            }
        }
        
        return pairs > 0 ? Double(totalDays) / Double(pairs) : nil
    }
    
    private func findMostRevisedScript() -> String? {
        let scriptRevisionCounts = Dictionary(grouping: submissionsWithDrafts, by: { $0.script?.title ?? "Unknown" })
            .mapValues { $0.count }
        
        return scriptRevisionCounts.max { $0.value < $1.value }?.key
    }
    
    private func findScriptWithMostDrafts() -> String? {
        let scriptDraftTotals = Dictionary(grouping: submissionsWithDrafts, by: { $0.script?.title ?? "Unknown" })
            .mapValues { subs in
                subs.compactMap { $0.draftNumber }.reduce(0, +)
            }
        
        return scriptDraftTotals.max { $0.value < $1.value }?.key
    }
    
    private func analyzeRevisionPatterns() -> [DraftPattern] {
        var patterns: [DraftPattern] = []
        
        // Pattern 1: Early drafters vs late drafters
        let earlyDrafts = submissionsWithDrafts.filter { ($0.draftNumber ?? 0) <= 2 }
        let lateDrafts = submissionsWithDrafts.filter { ($0.draftNumber ?? 0) >= 4 }
        
        patterns.append(DraftPattern(
            title: "Early Drafts (v1-2)",
            value: Double(earlyDrafts.count),
            description: "\(earlyDrafts.count) submissions",
            total: Double(submissionsWithDrafts.count),
            color: .green
        ))
        
        patterns.append(DraftPattern(
            title: "Late Drafts (v4+)",
            value: Double(lateDrafts.count),
            description: "\(lateDrafts.count) submissions",
            total: Double(submissionsWithDrafts.count),
            color: .orange
        ))
        
        // Pattern 2: Draft date tracking
        let withDates = submissionsWithDrafts.filter { $0.draftDate != nil }
        patterns.append(DraftPattern(
            title: "Draft Date Tracked",
            value: Double(withDates.count),
            description: "\(withDates.count) submissions",
            total: Double(submissionsWithDrafts.count),
            color: .blue
        ))
        
        return patterns
    }
}

struct DraftStats {
    let totalSubmissions: Int
    let submissionsWithDrafts: Int
    let totalDraftsSubmitted: Int
    let averageDraftNumber: Double
    let submissionsWithDraftDates: Int
    let averageDaysBetweenDrafts: Double?
    let mostRevisedScript: String?
    let scriptWithMostDrafts: String?
}

struct ScriptDraftStats {
    let totalSubmissions: Int
    let submissionsWithDrafts: Int
    let totalDrafts: Int
    let averageDraftNumber: Double
    let latestDraftDate: Date?
}

struct InsightRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(iconColor)
                .frame(width: 24)
            
            Text(title)
                .font(.avenirBody)
                .foregroundStyle(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.avenirHeadline)
                .foregroundColor(.primary)
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(8)
    }
}

struct DraftPattern: Identifiable {
    let id = UUID()
    let title: String
    let value: Double
    let description: String
    let total: Double
    let color: Color
    
    var percentage: Double {
        total > 0 ? (value / total * 100) : 0
    }
}

struct DraftPatternRow: View {
    let pattern: DraftPattern
    
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(pattern.title)
                    .font(.avenirHeadline)
                
                Spacer()
                
                Text(pattern.description)
                    .font(.avenirSubheadline)
                    .foregroundStyle(.secondary)
            }
            
            ProgressView(value: pattern.percentage / 100)
                .tint(pattern.color)
            
            Text(String(format: "%.0f%% of drafts", pattern.percentage))
                .font(.avenirCaption2)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(8)
    }
}

struct ScriptDraftRow: View {
    let script: Script
    let stats: ScriptDraftStats
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(script.title ?? "Untitled")
                    .font(.avenirHeadline)
                    .foregroundColor(.scriptBlue)
                
                Spacer()
                
                Text("v\(String(format: "%.1f", stats.averageDraftNumber)) avg")
                    .font(.avenirCaption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.1))
                    .foregroundColor(.blue)
                    .cornerRadius(4)
            }
            
            HStack {
                StatPill(
                    value: "\(stats.submissionsWithDrafts)",
                    label: "with drafts",
                    color: .blue
                )
                
                StatPill(
                    value: "\(stats.totalDrafts)",
                    label: "total drafts",
                    color: .dashboardGold
                )
                
                if let date = stats.latestDraftDate {
                    Spacer()
                    Text("Latest: \(date, format: .dateTime.month().day())")
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(12)
    }
}

struct StatPill: View {
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 2) {
            Text(value)
                .font(.avenirHeadline)
                .foregroundColor(color)
            Text(label)
                .font(.avenirCaption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(0.1))
        .cornerRadius(4)
    }
}

struct DraftSubmissionRow: View {
    let submission: Submission
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(submission.script?.title ?? "Unknown Script")
                    .font(.avenirHeadline)
                
                Spacer()
                
                if let draft = submission.draftNumber {
                    Text("v\(draft)")
                        .font(.avenirHeadline)
                        .foregroundColor(.blue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(4)
                }
            }
            
            HStack {
                Text(submission.recipient?.name ?? "Unknown")
                    .font(.avenirSubheadline)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                if let draftDate = submission.draftDate {
                    Label(draftDate.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(8)
    }
}

struct ScriptDraftDetailView: View {
    let script: Script
    @Environment(\.dismiss) private var dismiss
    
    private var submissionsWithDrafts: [Submission] {
        (script.submissions ?? []).filter { ($0.draftNumber ?? 0) > 0 }
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section("Overview") {
                    LabeledContent("Total Submissions", value: "\((script.submissions ?? []).count)")
                    LabeledContent("With Drafts", value: "\(submissionsWithDrafts.count)")
                    
                    let totalDrafts = submissionsWithDrafts.compactMap { $0.draftNumber }.reduce(0, +)
                    LabeledContent("Total Drafts", value: "\(totalDrafts)")
                    
                    let avgDraft = submissionsWithDrafts.isEmpty ? 0 :
                        Double(totalDrafts) / Double(submissionsWithDrafts.count)
                    LabeledContent("Average Draft", value: String(format: "%.1f", avgDraft))
                }
                
                Section("Draft History") {
                    ForEach(submissionsWithDrafts.sorted {
                        ($0.draftNumber ?? 0) > ($1.draftNumber ?? 0)
                    }) { submission in
                        VStack(alignment: .leading) {
                            HStack {
                                Text(submission.recipient?.name ?? "Unknown")
                                    .font(.avenirHeadline)
                                
                                Spacer()
                                
                                Text("v\(submission.draftNumber ?? 0)")
                                    .font(.avenirHeadline)
                                    .foregroundColor(.blue)
                            }
                            
                            if let date = submission.draftDate {
                                Text("Draft: \(date, format: .dateTime.month().day().year())")
                                    .font(.avenirCaption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Text("Submitted: \(submission.submittedDate?.formatted(date: .abbreviated, time: .omitted) ?? "Unknown")")
                                .font(.avenirCaption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle(script.title ?? "Draft Details")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
                #else
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
                #endif
            }
        }
    }
}
