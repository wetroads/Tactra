// Tactra/Views/Utils/ReportDetails/ResponseTimeReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

struct ResponseTimeReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]
    @Query private var recipients: [Recipient]
    @Query private var scripts: [Script]
    
    @State private var selectedGroupBy: GroupBy = .overall
    @State private var selectedDateRange: DateRange = .allTime
    @State private var selectedMetric: Metric = .averageResponse
    
    enum GroupBy: String, CaseIterable {
        case overall = "Overall"
        case byRecipient = "By Recipient"
        case byScript = "By Script"
        case byStatus = "By Status"
    }
    
    enum DateRange: String, CaseIterable {
        case allTime = "All Time"
        case thisYear = "This Year"
        case last90Days = "Last 90 Days"
        case last30Days = "Last 30 Days"
    }
    
    enum Metric: String, CaseIterable {
        case averageResponse = "Avg Response"
        case fastestResponse = "Fastest"
        case slowestResponse = "Slowest"
        case responseVolume = "Volume"
    }
    
    private var filteredSubmissions: [Submission] {
        let calendar = Calendar.current
        let now = Date()
        
        switch selectedDateRange {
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
    
    // Submissions that have received a response (not pending)
    private var respondedSubmissions: [Submission] {
        filteredSubmissions.filter {
            $0.status?.lowercased() != "submitted" &&
            $0.status?.lowercased() != "the silent no"
        }
    }
    
    private var responseTimeStats: ResponseTimeStats {
        let all = filteredSubmissions
        let responded = respondedSubmissions
        
        let responseTimes = calculateResponseTimes(for: responded)
        let avgTime = responseTimes.isEmpty ? 0 : responseTimes.reduce(0, +) / Double(responseTimes.count)
        let fastest = responseTimes.min() ?? 0
        let slowest = responseTimes.max() ?? 0
        
        // Calculate response rate
        let responseRate = all.count > 0 ? (Double(responded.count) / Double(all.count) * 100) : 0
        
        // Group by time buckets
        let withinWeek = responseTimes.filter { $0 <= 7 }.count
        let withinMonth = responseTimes.filter { $0 > 7 && $0 <= 30 }.count
        let overMonth = responseTimes.filter { $0 > 30 }.count
        
        return ResponseTimeStats(
            totalSubmissions: all.count,
            respondedCount: responded.count,
            responseRate: responseRate,
            averageResponseTime: avgTime,
            fastestResponseTime: fastest,
            slowestResponseTime: slowest,
            withinWeek: withinWeek,
            withinMonth: withinMonth,
            overMonth: overMonth,
            medianResponseTime: calculateMedian(responseTimes)
        )
    }
    
    private var groupedResponseData: [(name: String, stats: ResponseTimeStats, color: Color)] {
        switch selectedGroupBy {
        case .overall:
            return [("Overall", responseTimeStats, .dashboardGold)]
            
        case .byRecipient:
            return recipients.map { recipient in
                let recipientSubs = respondedSubmissions.filter { $0.recipient?.id == recipient.id }
                let stats = calculateStatsForSubmissions(recipientSubs)
                return (recipient.name ?? "Unknown", stats, .recipientGreen)
            }.filter { $0.stats.respondedCount > 0 }
            
        case .byScript:
            return scripts.map { script in
                let scriptSubs = respondedSubmissions.filter { $0.script?.id == script.id }
                let stats = calculateStatsForSubmissions(scriptSubs)
                return (script.title ?? "Untitled", stats, .scriptBlue)
            }.filter { $0.stats.respondedCount > 0 }
            
        case .byStatus:
            let statuses = ["discussing", "meeting set", "optioned", "passed", "contract negotiations"]
            return statuses.map { status in
                let statusSubs = respondedSubmissions.filter { $0.status?.lowercased() == status }
                let stats = calculateStatsForSubmissions(statusSubs)
                let color = statusSubs.first?.statusColor ?? .gray
                return (status.capitalized, stats, color)
            }.filter { $0.stats.respondedCount > 0 }
        }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // Controls
                    VStack(spacing: 12) {
                        Picker("Group By", selection: $selectedGroupBy) {
                            ForEach(GroupBy.allCases, id: \.self) { group in
                                Text(group.rawValue).tag(group)
                            }
                        }
                        .pickerStyle(.segmented)
                        
                        Picker("Date Range", selection: $selectedDateRange) {
                            ForEach(DateRange.allCases, id: \.self) { range in
                                Text(range.rawValue).tag(range)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(.horizontal)
                    
                    if respondedSubmissions.isEmpty {
                        // Empty state
                        VStack(spacing: 20) {
                            Image(systemName: "clock")
                                .font(.system(size: 60))
                                .foregroundStyle(.secondary)
                            
                            Text("No Response Data")
                                .font(.avenirTitle2)
                                .bold()
                            
                            Text("Submissions with responses will appear here")
                                .font(.avenirBody)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 60)
                    } else {
                        // Summary Cards
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            StatCard(
                                title: "Response Rate",
                                value: String(format: "%.0f%%", responseTimeStats.responseRate),
                                icon: "arrow.triangle.2.circlepath",
                                color: .blue
                            )
                            
                            StatCard(
                                title: "Avg Response",
                                value: String(format: "%.0f days", responseTimeStats.averageResponseTime),
                                icon: "clock.fill",
                                color: .dashboardGold
                            )
                            
                            StatCard(
                                title: "Fastest",
                                value: String(format: "%.0f days", responseTimeStats.fastestResponseTime),
                                icon: "bolt.fill",
                                color: .green
                            )
                            
                            StatCard(
                                title: "Slowest",
                                value: String(format: "%.0f days", responseTimeStats.slowestResponseTime),
                                icon: "tortoise.fill",
                                color: .red
                            )
                        }
                        .padding(.horizontal)
                        
                        // Response Time Distribution
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Response Time Distribution")
                                .font(.avenirTitle2)
                                .fontWeight(.bold)
                            
                            HStack(spacing: 0) {
                                DistributionSegment(
                                    count: responseTimeStats.withinWeek,
                                    total: responseTimeStats.respondedCount,
                                    label: "≤ 7 days",
                                    color: .green
                                )
                                
                                DistributionSegment(
                                    count: responseTimeStats.withinMonth,
                                    total: responseTimeStats.respondedCount,
                                    label: "8-30 days",
                                    color: .orange
                                )
                                
                                DistributionSegment(
                                    count: responseTimeStats.overMonth,
                                    total: responseTimeStats.respondedCount,
                                    label: "30+ days",
                                    color: .red
                                )
                            }
                            .frame(height: 40)
                            .cornerRadius(8)
                            
                            HStack {
                                ResponseTimeStatPill(
                                    value: String(format: "%.0f days", responseTimeStats.medianResponseTime),
                                    label: "Median",
                                    color: .purple
                                )
                                
                                Spacer()
                                
                                Text("\(responseTimeStats.respondedCount) responses")
                                    .font(.avenirCaption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.horizontal)
                        
                        // Metric Selector
                        Picker("Metric", selection: $selectedMetric) {
                            ForEach(Metric.allCases, id: \.self) { metric in
                                Text(metric.rawValue).tag(metric)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal)
                        
                        // Grouped Data
                        VStack(alignment: .leading, spacing: 16) {
                            Text("\(selectedGroupBy.rawValue) Breakdown")
                                .font(.avenirTitle2)
                                .fontWeight(.bold)
                            
                            ForEach(groupedResponseData, id: \.name) { item in
                                ResponseTimeRow(
                                    name: item.name,
                                    stats: item.stats,
                                    metric: selectedMetric,
                                    color: item.color
                                )
                            }
                        }
                        .padding(.horizontal)
                        
                        // Timeline Chart
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Response Trend")
                                .font(.avenirTitle2)
                                .fontWeight(.bold)
                            
                            ResponseTrendChart(submissions: respondedSubmissions)
                                .frame(height: 200)
                        }
                        .padding(.horizontal)
                        
                        // Best & Worst Performers
                        if selectedGroupBy == .byRecipient {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Best & Worst Responders")
                                    .font(.avenirTitle2)
                                    .fontWeight(.bold)
                                
                                let sorted = groupedResponseData.sorted { $0.stats.averageResponseTime < $1.stats.averageResponseTime }
                                
                                if let fastest = sorted.first {
                                    HStack {
                                        Image(systemName: "hare.fill")
                                            .foregroundColor(.green)
                                        Text("Fastest: \(fastest.name)")
                                            .font(.avenirHeadline)
                                        Spacer()
                                        Text(String(format: "%.0f days", fastest.stats.averageResponseTime))
                                            .font(.avenirHeadline)
                                            .foregroundColor(.green)
                                    }
                                    .padding()
                                    .background(Color.green.opacity(0.1))
                                    .cornerRadius(8)
                                }
                                
                                if let slowest = sorted.last, slowest.stats.respondedCount > 0 {
                                    HStack {
                                        Image(systemName: "tortoise.fill")
                                            .foregroundColor(.red)
                                        Text("Slowest: \(slowest.name)")
                                            .font(.avenirHeadline)
                                        Spacer()
                                        Text(String(format: "%.0f days", slowest.stats.averageResponseTime))
                                            .font(.avenirHeadline)
                                            .foregroundColor(.red)
                                    }
                                    .padding()
                                    .background(Color.red.opacity(0.1))
                                    .cornerRadius(8)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Response Time Analysis")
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
    
    private func calculateResponseTimes(for submissions: [Submission]) -> [Double] {
        return submissions.compactMap { submission in
            guard let submitted = submission.submittedDate else { return nil }
            // Days from submission date to today (time until response/current status)
            let days = Calendar.current.dateComponents([.day], from: submitted, to: Date()).day
            return Double(max(days ?? 0, 0))
        }
    }
    
    private func calculateMedian(_ times: [Double]) -> Double {
        guard !times.isEmpty else { return 0 }
        let sorted = times.sorted()
        let count = sorted.count
        
        if count % 2 == 0 {
            return (sorted[count/2 - 1] + sorted[count/2]) / 2
        } else {
            return sorted[count/2]
        }
    }
    
    private func calculateStatsForSubmissions(_ submissions: [Submission]) -> ResponseTimeStats {
        let responseTimes = calculateResponseTimes(for: submissions)
        let avgTime = responseTimes.isEmpty ? 0 : responseTimes.reduce(0, +) / Double(responseTimes.count)
        let fastest = responseTimes.min() ?? 0
        let slowest = responseTimes.max() ?? 0
        
        let withinWeek = responseTimes.filter { $0 <= 7 }.count
        let withinMonth = responseTimes.filter { $0 > 7 && $0 <= 30 }.count
        let overMonth = responseTimes.filter { $0 > 30 }.count
        
        return ResponseTimeStats(
            totalSubmissions: submissions.count,
            respondedCount: submissions.count,
            responseRate: 100,
            averageResponseTime: avgTime,
            fastestResponseTime: fastest,
            slowestResponseTime: slowest,
            withinWeek: withinWeek,
            withinMonth: withinMonth,
            overMonth: overMonth,
            medianResponseTime: calculateMedian(responseTimes)
        )
    }
}

struct ResponseTimeStats {
    let totalSubmissions: Int
    let respondedCount: Int
    let responseRate: Double
    let averageResponseTime: Double
    let fastestResponseTime: Double
    let slowestResponseTime: Double
    let withinWeek: Int
    let withinMonth: Int
    let overMonth: Int
    let medianResponseTime: Double
}

struct DistributionSegment: View {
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

struct ResponseTimeStatPill: View {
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

struct ResponseTimeRow: View {
    let name: String
    let stats: ResponseTimeStats
    let metric: ResponseTimeReportView.Metric
    let color: Color
    
    private var value: String {
        switch metric {
        case .averageResponse:
            return String(format: "%.0f days", stats.averageResponseTime)
        case .fastestResponse:
            return String(format: "%.0f days", stats.fastestResponseTime)
        case .slowestResponse:
            return String(format: "%.0f days", stats.slowestResponseTime)
        case .responseVolume:
            return "\(stats.respondedCount)"
        }
    }
    
    private var valueColor: Color {
        switch metric {
        case .averageResponse:
            return stats.averageResponseTime > 30 ? .red : (stats.averageResponseTime > 14 ? .orange : .green)
        case .fastestResponse:
            return .green
        case .slowestResponse:
            return .red
        case .responseVolume:
            return .blue
        }
    }
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                
                Text(name)
                    .font(.avenirHeadline)
                
                Spacer()
                
                Text(value)
                    .font(.avenirHeadline)
                    .foregroundColor(valueColor)
                
                Text("(\(stats.respondedCount) resp)")
                    .font(.avenirCaption)
                    .foregroundStyle(.secondary)
            }
            
            // Mini distribution bar
            HStack(spacing: 2) {
                Rectangle()
                    .fill(Color.green)
                    .frame(width: CGFloat(stats.withinWeek) * 5, height: 4)
                
                Rectangle()
                    .fill(Color.orange)
                    .frame(width: CGFloat(stats.withinMonth) * 5, height: 4)
                
                Rectangle()
                    .fill(Color.red)
                    .frame(width: CGFloat(stats.overMonth) * 5, height: 4)
                
                Spacer()
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(8)
    }
}

struct ResponseTrendChart: View {
    let submissions: [Submission]
    
    private var monthlyData: [(month: String, avgTime: Double)] {
        let calendar = Calendar.current
        let now = Date()
        var data: [(String, Double)] = []
        
        for i in (0..<12).reversed() {
            let month = calendar.date(byAdding: .month, value: -i, to: now) ?? now
            let nextMonth = calendar.date(byAdding: .month, value: 1, to: month) ?? month
            
            let monthSubs = submissions.filter { sub in
                guard let date = sub.submittedDate else { return false }
                return date >= month && date < nextMonth
            }
            
            let responseTimes = monthSubs.compactMap { sub -> Double? in
                guard let submitted = sub.submittedDate else { return nil }
                return Double(max(Calendar.current.dateComponents([.day], from: submitted, to: Date()).day ?? 0, 0))
            }
            
            let avgTime = responseTimes.isEmpty ? 0 : responseTimes.reduce(0, +) / Double(responseTimes.count)
            
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM"
            
            data.append((formatter.string(from: month), avgTime))
        }
        
        return data
    }
    
    var body: some View {
        GeometryReader { geometry in
            let maxTime = monthlyData.map { $0.avgTime }.max() ?? 1
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(monthlyData, id: \.month) { item in
                    VStack {
                        if item.avgTime > 0 {
                            Text(String(format: "%.0fd", item.avgTime))
                                .font(.avenirCaption2)
                                .foregroundColor(.blue)
                        }
                        
                        RoundedRectangle(cornerRadius: 4)
                            .fill(item.avgTime > 0 ? Color.blue : Color.secondary.opacity(0.1))
                            .frame(width: 20, height: maxTime > 0 ? CGFloat(item.avgTime) / CGFloat(maxTime) * 150 : 4)
                        
                        Text(item.month)
                            .font(.avenirCaption2)
                            .rotationEffect(.degrees(-45))
                            .frame(width: 40)
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}
