// Tactra/Views/Utils/ReportDetails/FollowUpAnalysisReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

struct FollowUpAnalysisReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]
    
    @State private var selectedView: ViewMode = .overview
    @State private var selectedTimeframe: Timeframe = .allTime
    
    enum ViewMode: String, CaseIterable {
        case overview = "Overview"
        case upcoming = "Upcoming"
        case history = "History"
        case patterns = "Patterns"
    }
    
    enum Timeframe: String, CaseIterable {
        case allTime = "All Time"
        case thisYear = "This Year"
        case last90Days = "Last 90 Days"
        case last30Days = "Last 30 Days"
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
        case .last30Days:
            let cutoff = calendar.date(byAdding: .day, value: -30, to: now) ?? now
            return submissions.filter { ($0.submittedDate ?? .distantPast) >= cutoff }
        }
    }
    
    private var followUpStats: FollowUpStats {
        let calendar = Calendar.current
        let now = Date()
        let today = calendar.startOfDay(for: now)
        
        let all = filteredSubmissions
        
        let overdue = all.filter { submission in
            guard let date = submission.followUpDate else { return false }
            return calendar.startOfDay(for: date) < today
        }.count
        
        let dueToday = all.filter { submission in
            guard let date = submission.followUpDate else { return false }
            return calendar.isDate(date, inSameDayAs: now)
        }.count
        
        let dueThisWeek = all.filter { submission in
            guard let date = submission.followUpDate else { return false }
            let days = calendar.dateComponents([.day], from: now, to: date).day ?? 0
            return days > 0 && days <= 7
        }.count
        
        let dueThisMonth = all.filter { submission in
            guard let date = submission.followUpDate else { return false }
            let days = calendar.dateComponents([.day], from: now, to: date).day ?? 0
            return days > 7 && days <= 30
        }.count
        
        let noFollowUp = all.filter { $0.followUpDate == nil }.count
        
        let avgFollowUpDays = all.compactMap { $0.followUpDays }.reduce(0, +) / max(1, all.count)
        
        return FollowUpStats(
            totalSubmissions: all.count,
            overdue: overdue,
            dueToday: dueToday,
            dueThisWeek: dueThisWeek,
            dueThisMonth: dueThisMonth,
            noFollowUp: noFollowUp,
            averageFollowUpDays: avgFollowUpDays
        )
    }
    
    private var upcomingFollowUps: [Submission] {
        let calendar = Calendar.current
        let now = Date()
        let thirtyDaysFromNow = calendar.date(byAdding: .day, value: 30, to: now) ?? now
        
        return filteredSubmissions
            .filter { submission in
                guard let date = submission.followUpDate else { return false }
                return date >= now && date <= thirtyDaysFromNow
            }
            .sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
    }
    
    private var followUpPatterns: [FollowUpPattern] {
        var patterns: [FollowUpPattern] = []
        
        // Pattern 1: Follow-up day preferences
        let followUpDays = filteredSubmissions.compactMap { $0.followUpDays }
        let dayCounts = Dictionary(grouping: followUpDays, by: { $0 })
        
        if let mostCommon = dayCounts.max(by: { $0.value.count < $1.value.count }) {
            patterns.append(FollowUpPattern(
                title: "Most Common Follow-up",
                value: "\(mostCommon.key) days",
                description: "Used \(mostCommon.value.count) times",
                icon: "number",
                color: .blue
            ))
        }
        
        // Pattern 2: Follow-up adherence
        let withFollowUp = filteredSubmissions.filter { $0.followUpDate != nil }
        let overdue = followUpStats.overdue
        
        patterns.append(FollowUpPattern(
            title: "Follow-up Adherence",
            value: String(format: "%.0f%%", adherenceRate),
            description: "\(withFollowUp.count - overdue) of \(withFollowUp.count) on time",
            icon: "checkmark.circle",
            color: adherenceRate > 70 ? .green : .orange
        ))
        
        return patterns
    }
    
    private var adherenceRate: Double {
        let withFollowUp = filteredSubmissions.filter { $0.followUpDate != nil }
        let onTime = withFollowUp.count - followUpStats.overdue
        return withFollowUp.count > 0 ? (Double(onTime) / Double(withFollowUp.count) * 100) : 0
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // Controls
                    VStack(spacing: 12) {
                        Picker("View", selection: $selectedView) {
                            ForEach(ViewMode.allCases, id: \.self) { view in
                                Text(view.rawValue).tag(view)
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
                    
                    switch selectedView {
                    case .overview:
                        overviewView
                    case .upcoming:
                        upcomingView
                    case .history:
                        historyView
                    case .patterns:
                        patternsView
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Follow-up Analysis")
            #if os(iOS)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.font(.avenirBody)
                }
            }
            #else
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.font(.avenirBody)
                }
            }
            #endif
            #else
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.font(.avenirBody)
                }
            }
            #endif
        }
    }
    
    private var overviewView: some View {
        Group {
            // Summary Cards
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatCard(
                    title: "Overdue",
                    value: "\(followUpStats.overdue)",
                    icon: "exclamationmark.triangle.fill",
                    color: .red
                )
                
                StatCard(
                    title: "Due Today",
                    value: "\(followUpStats.dueToday)",
                    icon: "clock.fill",
                    color: .orange
                )
                
                StatCard(
                    title: "This Week",
                    value: "\(followUpStats.dueThisWeek)",
                    icon: "calendar",
                    color: .blue
                )
                
                StatCard(
                    title: "This Month",
                    value: "\(followUpStats.dueThisMonth)",
                    icon: "calendar",
                    color: .green
                )
            }
            .padding(.horizontal)
            
            // Follow-up Timeline
            VStack(alignment: .leading, spacing: 16) {
                Text("Follow-up Timeline")
                    .font(.avenirTitle2)
                    .fontWeight(.bold)
                
                TimelineGauge(stats: followUpStats)
                    .frame(height: 80)
            }
            .padding(.horizontal)
            
            // Follow-up Distribution
            VStack(alignment: .leading, spacing: 16) {
                Text("Follow-up Distribution")
                    .font(.avenirTitle2)
                    .fontWeight(.bold)
                
                HStack(spacing: 0) {
                    FollowUpDistributionSegment(
                        count: followUpStats.overdue,
                        total: followUpStats.totalSubmissions,
                        label: "Overdue",
                        color: .red
                    )
                    
                    FollowUpDistributionSegment(
                        count: followUpStats.dueToday,
                        total: followUpStats.totalSubmissions,
                        label: "Today",
                        color: .orange
                    )
                    
                    FollowUpDistributionSegment(
                        count: followUpStats.dueThisWeek - followUpStats.dueToday,
                        total: followUpStats.totalSubmissions,
                        label: "This Week",
                        color: .blue
                    )
                    
                    FollowUpDistributionSegment(
                        count: followUpStats.dueThisMonth - followUpStats.dueThisWeek,
                        total: followUpStats.totalSubmissions,
                        label: "This Month",
                        color: .green
                    )
                    
                    FollowUpDistributionSegment(
                        count: followUpStats.noFollowUp,
                        total: followUpStats.totalSubmissions,
                        label: "None",
                        color: .gray
                    )
                }
                .frame(height: 40)
                .cornerRadius(8)
            }
            .padding(.horizontal)
            
            // Key Metrics
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricCard(
                    title: "Avg Follow-up",
                    value: "\(followUpStats.averageFollowUpDays) days",
                    icon: "number",
                    color: .purple
                )
                
                MetricCard(
                    title: "Adherence",
                    value: String(format: "%.0f%%", adherenceRate),
                    icon: "checkmark.seal.fill",
                    color: adherenceRate > 70 ? .green : .orange
                )
                
                MetricCard(
                    title: "With Follow-up",
                    value: "\(filteredSubmissions.filter { $0.followUpDate != nil }.count)",
                    icon: "bell.fill",
                    color: .blue
                )
                
                MetricCard(
                    title: "Without",
                    value: "\(followUpStats.noFollowUp)",
                    icon: "bell.slash.fill",
                    color: .gray
                )
            }
            .padding(.horizontal)
        }
    }
    
    private var upcomingView: some View {
        VStack(alignment: .leading, spacing: 16) {
            if upcomingFollowUps.isEmpty {
                HStack {
                    Text("No upcoming follow-ups in the next 30 days")
                        .font(.avenirBody)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding()
                }
                .background(Color.secondary.opacity(0.05))
                .cornerRadius(12)
                .padding(.horizontal)
            } else {
                ForEach(upcomingFollowUps) { submission in
                    UpcomingFollowUpCard(submission: submission)
                        .padding(.horizontal)
                    
                    if submission.id != upcomingFollowUps.last?.id {
                        Divider()
                            .padding(.horizontal)
                    }
                }
            }
        }
    }
    
    private var historyView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Recent Follow-up Activity")
                .font(.avenirTitle2)
                .fontWeight(.bold)
                .padding(.horizontal)
            
            let recentWithFollowUp = filteredSubmissions
                .filter { $0.followUpDate != nil }
                .sorted { ($0.followUpDate ?? .distantPast) > ($1.followUpDate ?? .distantPast) }
                .prefix(20)
            
            ForEach(Array(recentWithFollowUp)) { submission in
                FollowUpHistoryRow(submission: submission)
                    .padding(.horizontal)
                
                if submission.id != recentWithFollowUp.last?.id {
                    Divider()
                        .padding(.horizontal)
                }
            }
        }
    }
    
    private var patternsView: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Follow-up Patterns")
                .font(.avenirTitle2)
                .fontWeight(.bold)
                .padding(.horizontal)
            
            ForEach(followUpPatterns) { pattern in
                FollowUpPatternCard(pattern: pattern)
                    .padding(.horizontal)
            }
            
            // Follow-up Heat Map
            VStack(alignment: .leading, spacing: 12) {
                Text("Follow-up Density")
                    .font(.avenirHeadline)
                
                FollowUpHeatMap(submissions: filteredSubmissions)
                    .frame(height: 100)
            }
            .padding()
            .background(Color.secondary.opacity(0.05))
            .cornerRadius(12)
            .padding(.horizontal)
            
            // Recommendations
            VStack(alignment: .leading, spacing: 12) {
                Text("Recommendations")
                    .font(.avenirHeadline)
                
                if followUpStats.overdue > 0 {
                    RecommendationRow(
                        icon: "exclamationmark.triangle.fill",
                        iconColor: .red,
                        text: "You have \(followUpStats.overdue) overdue follow-ups that need attention"
                    )
                }
                
                if followUpStats.dueToday > 0 {
                    RecommendationRow(
                        icon: "clock.fill",
                        iconColor: .orange,
                        text: "\(followUpStats.dueToday) follow-ups due today"
                    )
                }
                
                if followUpStats.noFollowUp > 0 {
                    RecommendationRow(
                        icon: "bell.slash.fill",
                        iconColor: .gray,
                        text: "\(followUpStats.noFollowUp) submissions have no follow-up date set"
                    )
                }
                
                if adherenceRate < 70 {
                    RecommendationRow(
                        icon: "chart.line.downtrend.xyaxis",
                        iconColor: .orange,
                        text: "Follow-up adherence is low (\(String(format: "%.0f%%", adherenceRate))). Consider setting reminders."
                    )
                }
            }
            .padding()
            .background(Color.secondary.opacity(0.05))
            .cornerRadius(12)
            .padding(.horizontal)
        }
    }
}

struct FollowUpStats {
    let totalSubmissions: Int
    let overdue: Int
    let dueToday: Int
    let dueThisWeek: Int
    let dueThisMonth: Int
    let noFollowUp: Int
    let averageFollowUpDays: Int
}

struct TimelineGauge: View {
    let stats: FollowUpStats
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Background
                Rectangle()
                    .fill(Color.secondary.opacity(0.2))
                    .frame(height: 20)
                    .cornerRadius(10)
                
                // Overdue section
                if stats.overdue > 0 {
                    Rectangle()
                        .fill(Color.red)
                        .frame(width: CGFloat(stats.overdue) / CGFloat(max(1, stats.totalSubmissions)) * geometry.size.width, height: 20)
                        .cornerRadius(10)
                }
                
                // Today marker
                if stats.dueToday > 0 {
                    let position = CGFloat(stats.overdue) / CGFloat(max(1, stats.totalSubmissions)) * geometry.size.width
                    VStack {
                        Triangle()
                            .fill(Color.orange)
                            .frame(width: 10, height: 10)
                            .offset(y: -15)
                        
                        Text("TODAY")
                            .font(.avenirCaption2)
                            .foregroundColor(.orange)
                            .offset(y: -15)
                    }
                    .position(x: position, y: 10)
                }
            }
        }
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct FollowUpDistributionSegment: View {
    let count: Int
    let total: Int
    let label: String
    let color: Color
    
    var percentage: Double {
        total > 0 ? (Double(count) / Double(total) * 100) : 0
    }
    
    var body: some View {
        VStack {
            Rectangle()
                .fill(color)
                .frame(maxWidth: .infinity)
                .overlay(
                    Text(String(format: "%.0f%%", percentage))
                        .font(.avenirCaption2)
                        .foregroundColor(.white)
                        .fontWeight(.bold)
                )
            
            Text(label)
                .font(.avenirCaption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(color)
                
                Spacer()
            }
            
            Text(value)
                .font(.avenirTitle2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.avenirCaption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

struct UpcomingFollowUpCard: View {
    let submission: Submission
    
    private var daysUntil: Int {
        guard let date = submission.followUpDate else { return 0 }
        return Calendar.current.dateComponents([.day], from: Date(), to: date).day ?? 0
    }
    
    private var urgencyColor: Color {
        if daysUntil < 0 {
            return .red
        } else if daysUntil == 0 {
            return .orange
        } else if daysUntil <= 3 {
            return .yellow
        } else {
            return .green
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(submission.script?.title ?? "Unknown Script")
                        .font(.avenirHeadline)
                    
                    Text(submission.recipient?.name ?? "Unknown")
                        .font(.avenirSubheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                // Urgency badge
                Text(daysUntil < 0 ? "OVERDUE" : daysUntil == 0 ? "TODAY" : "\(daysUntil) days")
                    .font(.avenirCaption)
                    .fontWeight(.bold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(urgencyColor.opacity(0.2))
                    .foregroundColor(urgencyColor)
                    .cornerRadius(4)
            }
            
            if let date = submission.followUpDate {
                HStack {
                    Label(date.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                        .font(.avenirCaption)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    Label(submission.statusDisplayName, systemImage: "tag")
                        .font(.avenirCaption)
                        .foregroundColor(submission.statusColor)
                }
            }
            
            // Quick action buttons
            HStack {
                if let email = submission.recipient?.email, !email.isEmpty {
                    Button {
                        if let url = URL(string: "mailto:\(email)") {
                            #if os(iOS)
                            UIApplication.shared.open(url)
                            #else
                            NSWorkspace.shared.open(url)
                            #endif
                        }
                    } label: {
                        Label("Email", systemImage: "envelope")
                            .font(.avenirCaption)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(Color.blue.opacity(0.1))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                    }
                }
                
                Button {
                    // Snooze action
                } label: {
                    Label("Snooze", systemImage: "clock")
                        .font(.avenirCaption)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Color.orange.opacity(0.1))
                        .foregroundColor(.orange)
                        .cornerRadius(4)
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(12)
    }
}

struct FollowUpHistoryRow: View {
    let submission: Submission
    
    private var wasOnTime: Bool {
        guard let date = submission.followUpDate else { return true }
        return date >= Date()
    }
    
    var body: some View {
        HStack {
            // Status icon
            Image(systemName: wasOnTime ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .foregroundColor(wasOnTime ? .green : .red)
                .font(.title2)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(submission.script?.title ?? "Unknown")
                    .font(.avenirHeadline)
                
                Text(submission.recipient?.name ?? "Unknown")
                    .font(.avenirSubheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                if let date = submission.followUpDate {
                    Text(date, format: .dateTime.month().day())
                        .font(.avenirHeadline)
                    
                    if let days = submission.followUpDays {
                        Text("\(days) days")
                            .font(.avenirCaption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding()
        .background(wasOnTime ? Color.green.opacity(0.05) : Color.red.opacity(0.05))
        .cornerRadius(8)
    }
}

struct FollowUpPattern: Identifiable {
    let id = UUID()
    let title: String
    let value: String
    let description: String
    let icon: String
    let color: Color
}

struct FollowUpPatternCard: View {
    let pattern: FollowUpPattern
    
    var body: some View {
        HStack {
            Image(systemName: pattern.icon)
                .font(.title2)
                .foregroundColor(pattern.color)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(pattern.title)
                    .font(.avenirHeadline)
                
                Text(pattern.description)
                    .font(.avenirCaption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Text(pattern.value)
                .font(.avenirTitle2)
                .fontWeight(.bold)
                .foregroundColor(pattern.color)
        }
        .padding()
        .background(pattern.color.opacity(0.1))
        .cornerRadius(12)
    }
}

struct RecommendationRow: View {
    let icon: String
    let iconColor: Color
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(iconColor)
                .font(.title3)
            
            Text(text)
                .font(.avenirBody)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct FollowUpHeatMap: View {
    let submissions: [Submission]
    
    private let columns = Array(repeating: GridItem(.fixed(12), spacing: 2), count: 52)
    
    private var weeklyFollowUps: [Int] {
        let calendar = Calendar.current
        var weeks = Array(repeating: 0, count: 52)
        
        for submission in submissions {
            guard let date = submission.followUpDate,
                  let week = calendar.dateComponents([.weekOfYear], from: date).weekOfYear,
                  week > 0 && week <= 52 else { continue }
            
            weeks[week - 1] += 1
        }
        
        return weeks
    }
    
    var body: some View {
        LazyVGrid(columns: columns, spacing: 2) {
            ForEach(0..<52, id: \.self) { week in
                let count = weeklyFollowUps[week]
                RoundedRectangle(cornerRadius: 2)
                    .fill(colorForCount(count))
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
    
    private func colorForCount(_ count: Int) -> Color {
        switch count {
        case 0:
            return Color.secondary.opacity(0.1)
        case 1:
            return Color.green.opacity(0.3)
        case 2:
            return Color.green.opacity(0.5)
        case 3:
            return Color.green.opacity(0.7)
        default:
            return Color.green
        }
    }
}
