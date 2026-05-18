// Tactra/Views/Utils/ReportDetails/TimelineReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

struct TimelineReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]
    
    @State private var selectedTimeframe: Timeframe = .monthly
    @State private var selectedYear = Calendar.current.component(.year, from: Date())
    
    enum Timeframe: String, CaseIterable {
        case weekly = "Weekly"
        case monthly = "Monthly"
        case quarterly = "Quarterly"
        case yearly = "Yearly"
    }
    
    private var availableYears: [Int] {
        let years = submissions.compactMap { submission in
            Calendar.current.component(.year, from: submission.submittedDate ?? Date())
        }
        return Array(Set(years)).sorted().reversed()
    }
    
    private var timelineData: [TimelineEntry] {
        let calendar = Calendar.current
        let filteredSubs = submissions.filter { submission in
            guard let date = submission.submittedDate else { return false }
            return calendar.component(.year, from: date) == selectedYear
        }
        
        switch selectedTimeframe {
        case .weekly:
            return generateWeeklyData(submissions: filteredSubs)
        case .monthly:
            return generateMonthlyData(submissions: filteredSubs)
        case .quarterly:
            return generateQuarterlyData(submissions: filteredSubs)
        case .yearly:
            return generateYearlyData(submissions: filteredSubs)
        }
    }
    
    private var upcomingFollowUps: [Submission] {
        let calendar = Calendar.current
        let now = Date()
        let thirtyDaysFromNow = calendar.date(byAdding: .day, value: 30, to: now) ?? now
        
        return submissions
            .filter { submission in
                guard let date = submission.followUpDate else { return false }
                return date >= now && date <= thirtyDaysFromNow
            }
            .sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // Header Controls
                    VStack(spacing: 12) {
                        // Year Picker
                        Picker("Year", selection: $selectedYear) {
                            ForEach(availableYears.isEmpty ? [selectedYear] : availableYears, id: \.self) { year in
                                Text(String(year)).tag(year)
                            }
                        }
                        .pickerStyle(.segmented)
                        
                        // Timeframe Picker
                        Picker("Timeframe", selection: $selectedTimeframe) {
                            ForEach(Timeframe.allCases, id: \.self) { timeframe in
                                Text(timeframe.rawValue).tag(timeframe)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(.horizontal)
                    
                    // Submission Timeline Chart
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Submission Timeline")
                            .font(.avenirTitle2)
                            .fontWeight(.bold)
                            .padding(.horizontal)
                        
                        if timelineData.isEmpty {
                            HStack {
                                Text("No submissions in \(selectedYear)")
                                    .font(.avenirBody)
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding()
                            }
                            .background(Color.secondary.opacity(0.05))
                            .cornerRadius(12)
                            .padding(.horizontal)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(alignment: .bottom, spacing: 16) {
                                    ForEach(timelineData) { entry in
                                        VStack {
                                            Text("\(entry.count)")
                                                .font(.avenirCaption)
                                                .fontWeight(.bold)
                                            
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(entry.hasPositiveOutcome ? Color.green : Color.dashboardGold)
                                                .frame(width: 40, height: CGFloat(entry.count) * 10)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 4)
                                                        .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                                                )
                                            
                                            Text(entry.label)
                                                .font(.avenirCaption2)
                                                .rotationEffect(.degrees(-45))
                                                .frame(width: 60)
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                            .frame(height: 200)
                            
                            // Legend
                            HStack(spacing: 16) {
                                HStack {
                                    Circle()
                                        .fill(Color.dashboardGold)
                                        .frame(width: 8, height: 8)
                                    Text("Submissions")
                                        .font(.avenirCaption2)
                                }
                                
                                HStack {
                                    Circle()
                                        .fill(Color.green)
                                        .frame(width: 8, height: 8)
                                    Text("Has Positive Outcome")
                                        .font(.avenirCaption2)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    // Summary Stats
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(
                            title: "Total (\(selectedYear))",
                            value: "\(timelineData.reduce(0) { $0 + $1.count })",
                            icon: "tray.full",
                            color: .dashboardGold
                        )
                        
                        StatCard(
                            title: "Peak Month",
                            value: timelineData.max(by: { $0.count < $1.count })?.label ?? "-",
                            icon: "chart.line.uptrend.xyaxis",
                            color: .green
                        )
                        
                        StatCard(
                            title: "Monthly Avg",
                            value: String(format: "%.1f", averagePerPeriod),
                            icon: "number",
                            color: .blue
                        )
                        
                        StatCard(
                            title: "Positive Rate",
                            value: String(format: "%.0f%%", positiveOutcomeRate),
                            icon: "checkmark.circle",
                            color: .green
                        )
                    }
                    .padding(.horizontal)
                    
                    // Upcoming Follow-ups
                    if !upcomingFollowUps.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Upcoming Follow-ups (Next 30 Days)")
                                .font(.avenirTitle2)
                                .fontWeight(.bold)
                                .padding(.horizontal)
                            
                            ForEach(upcomingFollowUps) { submission in
                                UpcomingFollowUpRow(submission: submission)
                                    .padding(.horizontal)
                            }
                        }
                    }
                    
                    // Submission Heat Map
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Activity Heat Map")
                            .font(.avenirTitle2)
                            .fontWeight(.bold)
                            .padding(.horizontal)
                        
                        SubmissionHeatMap(submissions: submissions, year: selectedYear)
                            .padding(.horizontal)
                            .frame(height: 150)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Timeline Analysis")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.avenirBody)
                }
            }
            #else
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.font(.avenirBody)
                }
            }
            #endif
        }
    }
    
    private var averagePerPeriod: Double {
        let total = timelineData.reduce(0) { $0 + $1.count }
        return timelineData.count > 0 ? Double(total) / Double(timelineData.count) : 0
    }
    
    private var positiveOutcomeRate: Double {
        let total = timelineData.reduce(0) { $0 + $1.count }
        let positive = timelineData.filter { $0.hasPositiveOutcome }.reduce(0) { $0 + $1.count }
        return total > 0 ? (Double(positive) / Double(total) * 100) : 0
    }
    
    private func generateWeeklyData(submissions: [Submission]) -> [TimelineEntry] {
        let calendar = Calendar.current
        let weeks = stride(from: 1, through: 52, by: 4) // Show every 4th week to avoid clutter
        var entries: [TimelineEntry] = []
        
        for week in weeks {
            let weekStart = calendar.date(from: DateComponents(year: selectedYear, weekday: 1, weekOfYear: week)) ?? Date()
            let weekEnd = calendar.date(byAdding: .day, value: 7, to: weekStart) ?? Date()
            
            let weekSubs = submissions.filter { submission in
                guard let date = submission.submittedDate else { return false }
                return date >= weekStart && date < weekEnd
            }
            
            let hasPositive = weekSubs.contains { sub in
                let status = sub.status?.lowercased() ?? ""
                return status == "optioned" || status == "meeting set" || status == "negotiating" || status == "call"
            }
            
            entries.append(TimelineEntry(
                label: "W\(week)",
                count: weekSubs.count,
                hasPositiveOutcome: hasPositive
            ))
        }
        
        return entries
    }
    
    private func generateMonthlyData(submissions: [Submission]) -> [TimelineEntry] {
        let months = 1...12
        var entries: [TimelineEntry] = []
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"
        
        for month in months {
            let monthSubs = submissions.filter { submission in
                guard let date = submission.submittedDate else { return false }
                return Calendar.current.component(.month, from: date) == month
            }
            
            let hasPositive = monthSubs.contains { sub in
                let status = sub.status?.lowercased() ?? ""
                return status == "optioned" || status == "meeting set" || status == "negotiating" || status == "call"
            }
            
            let date = Calendar.current.date(from: DateComponents(year: 2000, month: month)) ?? Date()
            
            entries.append(TimelineEntry(
                label: formatter.string(from: date),
                count: monthSubs.count,
                hasPositiveOutcome: hasPositive
            ))
        }
        
        return entries
    }
    
    private func generateQuarterlyData(submissions: [Submission]) -> [TimelineEntry] {
        let quarters = ["Q1 (Jan-Mar)", "Q2 (Apr-Jun)", "Q3 (Jul-Sep)", "Q4 (Oct-Dec)"]
        var entries: [TimelineEntry] = []
        
        for (index, quarter) in quarters.enumerated() {
            let startMonth = index * 3 + 1
            let endMonth = startMonth + 2
            
            let quarterSubs = submissions.filter { submission in
                guard let date = submission.submittedDate else { return false }
                let month = Calendar.current.component(.month, from: date)
                return month >= startMonth && month <= endMonth
            }
            
            let hasPositive = quarterSubs.contains { sub in
                let status = sub.status?.lowercased() ?? ""
                return status == "optioned" || status == "meeting set" || status == "negotiating" || status == "call"
            }
            
            entries.append(TimelineEntry(
                label: String(quarter.prefix(2)),
                count: quarterSubs.count,
                hasPositiveOutcome: hasPositive
            ))
        }
        
        return entries
    }
    
    private func generateYearlyData(submissions: [Submission]) -> [TimelineEntry] {
        let years = Array(Set(submissions.compactMap { submission in
            Calendar.current.component(.year, from: submission.submittedDate ?? Date())
        })).sorted()
        
        return years.map { year in
            let yearSubs = submissions.filter { submission in
                guard let date = submission.submittedDate else { return false }
                return Calendar.current.component(.year, from: date) == year
            }
            
            let hasPositive = yearSubs.contains { sub in
                let status = sub.status?.lowercased() ?? ""
                return status == "optioned" || status == "meeting set" || status == "negotiating" || status == "call"
            }
            
            return TimelineEntry(
                label: String(year),
                count: yearSubs.count,
                hasPositiveOutcome: hasPositive
            )
        }
    }
}

struct TimelineEntry: Identifiable {
    let id = UUID()
    let label: String
    let count: Int
    let hasPositiveOutcome: Bool
}

struct UpcomingFollowUpRow: View {
    let submission: Submission
    
    private var daysUntil: Int {
        guard let date = submission.followUpDate else { return 0 }
        return Calendar.current.dateComponents([.day], from: Date(), to: date).day ?? 0
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(submission.script?.title ?? "Unknown Script")
                    .font(.avenirHeadline)
                
                HStack {
                    Text(submission.recipient?.name ?? "Unknown")
                        .font(.avenirSubheadline)
                        .foregroundStyle(.secondary)
                    
                    Text("•")
                        .foregroundStyle(.secondary)
                    
                    Text(submission.statusDisplayName)
                        .font(.avenirCaption2)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(submission.statusColor.opacity(0.2))
                        .foregroundStyle(submission.statusColor)
                        .cornerRadius(2)
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing) {
                if let date = submission.followUpDate {
                    Text(date, format: .dateTime.month().day())
                        .font(.avenirHeadline)
                    
                    Text("in \(daysUntil) days")
                        .font(.avenirCaption2)
                        .foregroundColor(daysUntil <= 3 ? .orange : .secondary)
                }
            }
        }
        .padding()
        .background(daysUntil <= 3 ? Color.orange.opacity(0.1) : Color.secondary.opacity(0.05))
        .cornerRadius(12)
    }
}

struct SubmissionHeatMap: View {
    let submissions: [Submission]
    let year: Int
    
    private let columns = Array(repeating: GridItem(.fixed(12), spacing: 2), count: 52)
    
    private var weeklyActivity: [Bool] {
        let calendar = Calendar.current
        var weeks = Array(repeating: false, count: 52)
        
        for submission in submissions {
            guard let date = submission.submittedDate,
                  calendar.component(.year, from: date) == year,
                  let week = calendar.dateComponents([.weekOfYear], from: date).weekOfYear,
                  week > 0 && week <= 52 else { continue }
            
            weeks[week - 1] = true
        }
        
        return weeks
    }
    
    var body: some View {
        LazyVGrid(columns: columns, spacing: 2) {
            ForEach(0..<52, id: \.self) { week in
                RoundedRectangle(cornerRadius: 2)
                    .fill(weeklyActivity[week] ? Color.dashboardGold : Color.secondary.opacity(0.1))
                    .frame(width: 12, height: 12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 2)
                            .stroke(Color.secondary.opacity(0.2), lineWidth: 0.5)
                    )
            }
        }
        .padding(4)
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(8)
    }
}
