// Tactra/Views/Utils/ReportDetails/SuccessRateReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

struct SuccessRateReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]
    @Query private var scripts: [Script]
    @Query private var recipients: [Recipient]
    
    @State private var selectedGroupBy: GroupBy = .overall
    @State private var selectedDateRange: DateRange = .allTime
    @State private var selectedMetric: Metric = .successRate
    
    enum GroupBy: String, CaseIterable {
        case overall = "Overall"
        case byScript = "By Script"
        case byRecipientType = "By Recipient Type"
        case byFormat = "By Format"
    }
    
    enum DateRange: String, CaseIterable {
        case allTime = "All Time"
        case thisYear = "This Year"
        case last90Days = "Last 90 Days"
        case last30Days = "Last 30 Days"
    }
    
    enum Metric: String, CaseIterable {
        case successRate = "Success Rate"
        case passRate = "Pass Rate"
        case pendingRate = "Pending Rate"
        case responseRate = "Response Rate"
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
    
    private var successStats: SuccessStats {
        let total = filteredSubmissions.count
        let successful = filteredSubmissions.filter {
            $0.status?.lowercased() == "optioned" ||
            $0.status?.lowercased() == "meeting set" ||
            $0.status?.lowercased() == "negotiating" ||
            $0.status?.lowercased() == "call"
        }.count
        
        let passed = filteredSubmissions.filter {
            $0.status?.lowercased() == "passed"
        }.count
        
        let pending = filteredSubmissions.filter {
            $0.status?.lowercased() == "submitted" ||
            $0.status?.lowercased() == "assistant read" ||
            $0.status?.lowercased() == "coverage done" ||
            $0.status?.lowercased() == "exec read"
        }.count
        
        let silentNo = filteredSubmissions.filter {
            $0.status?.lowercased() == "the silent no"
        }.count
        
        return SuccessStats(
            total: total,
            successful: successful,
            passed: passed,
            pending: pending,
            silentNo: silentNo
        )
    }
    
    private var groupedData: [(name: String, stats: SuccessStats, color: Color)] {
        switch selectedGroupBy {
        case .overall:
            return [("Overall", successStats, .dashboardGold)]
            
        case .byScript:
            return scripts.map { script in
                let scriptSubs = filteredSubmissions.filter { $0.script?.id == script.id }
                let stats = SuccessStats(from: scriptSubs)
                return (script.title ?? "Untitled", stats, .scriptBlue)
            }.filter { $0.stats.total > 0 }
            
        case .byRecipientType:
            let types = ["producer", "director", "manager", "agent", "studio", "investor", "contest", "fellowship"]
            return types.map { type in
                let typeSubs = filteredSubmissions.filter { $0.recipient?.type == type }
                let stats = SuccessStats(from: typeSubs)
                return (type.capitalized, stats, colorForRecipientType(type))
            }.filter { $0.stats.total > 0 }
            
        case .byFormat:
            let formats = ["Feature", "TV", "Short", "Query"]
            let colors: [Color] = [.blue, .green, .orange, .purple]
            return formats.enumerated().map { index, format in
                let formatSubs = filteredSubmissions.filter { $0.script?.format == format }
                let stats = SuccessStats(from: formatSubs)
                return (format, stats, colors[index])
            }.filter { $0.stats.total > 0 }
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
                    
                    if filteredSubmissions.isEmpty {
                        // Empty state
                        VStack(spacing: 20) {
                            Image(systemName: "chart.line.uptrend.xyaxis")
                                .font(.system(size: 60))
                                .foregroundStyle(.secondary)
                            
                            Text("No Data Available")
                                .font(.avenirTitle2)
                                .bold()
                            
                            Text("Submissions will appear here for the selected date range")
                                .font(.avenirBody)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 60)
                    } else {
                        // Overall Success Rate Card
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Overall Performance")
                                .font(.avenirTitle2)
                                .fontWeight(.bold)
                            
                            HStack(spacing: 20) {
                                // Success Rate Gauge
                                SuccessGaugeView(
                                    rate: successStats.successRate,
                                    label: "Success Rate",
                                    color: .green
                                )
                                .frame(width: 120, height: 120)
                                
                                VStack(alignment: .leading, spacing: 8) {
                                    StatRow(
                                        label: "Total Submissions",
                                        value: "\(successStats.total)",
                                        color: .secondary
                                    )
                                    
                                    StatRow(
                                        label: "Successful",
                                        value: "\(successStats.successful)",
                                        color: .green
                                    )
                                    
                                    StatRow(
                                        label: "Passed",
                                        value: "\(successStats.passed)",
                                        color: .red
                                    )
                                    
                                    StatRow(
                                        label: "Pending",
                                        value: "\(successStats.pending)",
                                        color: .blue
                                    )
                                }
                            }
                        }
                        .padding()
                        .background(Color.secondary.opacity(0.05))
                        .cornerRadius(12)
                        .padding(.horizontal)
                        
                        // Metric Selector
                        Picker("Metric", selection: $selectedMetric) {
                            ForEach(Metric.allCases, id: \.self) { metric in
                                Text(metric.rawValue).tag(metric)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal)
                        
                        // Grouped Data Chart
                        VStack(alignment: .leading, spacing: 16) {
                            Text("\(selectedGroupBy.rawValue) Analysis")
                                .font(.avenirTitle2)
                                .fontWeight(.bold)
                            
                            ForEach(groupedData, id: \.name) { item in
                                GroupPerformanceRow(
                                    name: item.name,
                                    stats: item.stats,
                                    metric: selectedMetric,
                                    color: item.color
                                )
                            }
                        }
                        .padding(.horizontal)
                        
                        // Success Factors Analysis
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Success Factors")
                                .font(.avenirTitle2)
                                .fontWeight(.bold)
                            
                            FactorAnalysisView(submissions: filteredSubmissions)
                        }
                        .padding(.horizontal)
                        
                        // Best & Worst Performers
                        if selectedGroupBy == .byScript || selectedGroupBy == .byFormat {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Best & Worst Performers")
                                    .font(.avenirTitle2)
                                    .fontWeight(.bold)
                                
                                let sorted = groupedData.sorted { $0.stats.successRate > $1.stats.successRate }
                                
                                if let best = sorted.first {
                                    HStack {
                                        Image(systemName: "crown.fill")
                                            .foregroundColor(.yellow)
                                        Text("Best: \(best.name)")
                                            .font(.avenirHeadline)
                                        Spacer()
                                        Text(String(format: "%.0f%%", best.stats.successRate))
                                            .font(.avenirHeadline)
                                            .foregroundColor(.green)
                                    }
                                    .padding()
                                    .background(Color.green.opacity(0.1))
                                    .cornerRadius(8)
                                }
                                
                                if let worst = sorted.last, worst.stats.total > 0 {
                                    HStack {
                                        Image(systemName: "exclamationmark.triangle")
                                            .foregroundColor(.red)
                                        Text("Worst: \(worst.name)")
                                            .font(.avenirHeadline)
                                        Spacer()
                                        Text(String(format: "%.0f%%", worst.stats.successRate))
                                            .font(.avenirHeadline)
                                            .foregroundColor(.red)
                                    }
                                    .padding()
                                    .background(Color.red.opacity(0.1))
                                    .cornerRadius(8)
                                }
                            }
                        }
                        
                        // Trend Analysis
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Success Trend")
                                .font(.avenirTitle2)
                                .fontWeight(.bold)
                            
                            SuccessTrendChart(submissions: filteredSubmissions)
                                .frame(height: 200)
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Success Rate Analysis")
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
    
    private func colorForRecipientType(_ type: String) -> Color {
        switch type {
        case "producer": return .purple
        case "director": return .blue
        case "manager": return .green
        case "agent": return .orange
        case "studio": return .red
        case "investor": return .yellow
        case "contest": return .pink
        case "fellowship": return .indigo
        default: return .gray
        }
    }
}

struct SuccessStats {
    let total: Int
    let successful: Int
    let passed: Int
    let pending: Int
    let silentNo: Int
    
    var successRate: Double {
        total > 0 ? (Double(successful) / Double(total) * 100) : 0
    }
    
    var passRate: Double {
        total > 0 ? (Double(passed) / Double(total) * 100) : 0
    }
    
    var pendingRate: Double {
        total > 0 ? (Double(pending) / Double(total) * 100) : 0
    }
    
    var silentNoRate: Double {
        total > 0 ? (Double(silentNo) / Double(total) * 100) : 0
    }
    
    var responseRate: Double {
        let responded = successful + passed + silentNo
        return total > 0 ? (Double(responded) / Double(total) * 100) : 0
    }
    
    init(total: Int, successful: Int, passed: Int, pending: Int, silentNo: Int) {
        self.total = total
        self.successful = successful
        self.passed = passed
        self.pending = pending
        self.silentNo = silentNo
    }
    
    init(from submissions: [Submission]) {
        self.total = submissions.count
        self.successful = submissions.filter {
            $0.status?.lowercased() == "optioned" ||
            $0.status?.lowercased() == "meeting set" ||
            $0.status?.lowercased() == "negotiating" ||
            $0.status?.lowercased() == "call"
        }.count
        self.passed = submissions.filter {
            $0.status?.lowercased() == "passed"
        }.count
        self.pending = submissions.filter {
            $0.status?.lowercased() == "submitted" ||
            $0.status?.lowercased() == "assistant read" ||
            $0.status?.lowercased() == "coverage done" ||
            $0.status?.lowercased() == "exec read"
        }.count
        self.silentNo = submissions.filter {
            $0.status?.lowercased() == "the silent no"
        }.count
    }
}

struct SuccessGaugeView: View {
    let rate: Double
    let label: String
    let color: Color
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.2), lineWidth: 12)
            
            Circle()
                .trim(from: 0, to: CGFloat(rate / 100))
                .stroke(color, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
            
            VStack {
                Text(String(format: "%.0f%%", rate))
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(color)
                Text(label)
                    .font(.avenirCaption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct StatRow: View {
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack {
            Text(label)
                .font(.avenirSubheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.avenirHeadline)
                .foregroundColor(color)
        }
    }
}

struct GroupPerformanceRow: View {
    let name: String
    let stats: SuccessStats
    let metric: SuccessRateReportView.Metric
    let color: Color
    
    private var value: Double {
        switch metric {
        case .successRate: return stats.successRate
        case .passRate: return stats.passRate
        case .pendingRate: return stats.pendingRate
        case .responseRate: return stats.responseRate
        }
    }
    
    private var valueColor: Color {
        switch metric {
        case .successRate: return value > 50 ? .green : .orange
        case .passRate: return value > 30 ? .red : .orange
        case .pendingRate: return .blue
        case .responseRate: return value > 50 ? .green : .orange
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
                
                Text(String(format: "%.0f%%", value))
                    .font(.avenirHeadline)
                    .foregroundColor(valueColor)
                
                Text("(\(stats.total) subs)")
                    .font(.avenirCaption)
                    .foregroundStyle(.secondary)
            }
            
            ProgressView(value: value / 100)
                .tint(valueColor)
            
            HStack {
                Text("✓ \(stats.successful)")
                    .font(.avenirCaption2)
                    .foregroundColor(.green)
                
                Text("✗ \(stats.passed)")
                    .font(.avenirCaption2)
                    .foregroundColor(.red)
                
                Text("⋯ \(stats.pending)")
                    .font(.avenirCaption2)
                    .foregroundColor(.blue)
                
                Spacer()
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(8)
    }
}

struct FactorAnalysisView: View {
    let submissions: [Submission]
    
    private var factors: [Factor] {
        [
            Factor(
                name: "Has Phone Contact",
                value: submissions.filter { !($0.recipient?.phone?.isEmpty ?? true) }.count,
                total: submissions.count,
                color: .green
            ),
            Factor(
                name: "Has Email Contact",
                value: submissions.filter { !($0.recipient?.email?.isEmpty ?? true) }.count,
                total: submissions.count,
                color: .blue
            ),
            Factor(
                name: "Follow-up ≤ 30 days",
                value: submissions.filter { ($0.followUpDays ?? 30) <= 30 }.count,
                total: submissions.count,
                color: .orange
            ),
            Factor(
                name: "Multiple Drafts",
                value: submissions.filter { ($0.draftNumber ?? 0) > 1 }.count,
                total: submissions.count,
                color: .purple
            )
        ]
    }
    
    var body: some View {
        VStack(spacing: 12) {
            ForEach(factors) { factor in
                HStack {
                    Text(factor.name)
                        .font(.avenirBody)
                    
                    Spacer()
                    
                    Text("\(factor.value)")
                        .font(.avenirHeadline)
                        .foregroundColor(factor.color)
                    
                    Text(String(format: "(%.0f%%)", factor.percentage))
                        .font(.avenirCaption)
                        .foregroundStyle(.secondary)
                }
                
                ProgressView(value: factor.percentage / 100)
                    .tint(factor.color)
            }
        }
    }
}

struct Factor: Identifiable {
    let id = UUID()
    let name: String
    let value: Int
    let total: Int
    let color: Color
    
    var percentage: Double {
        total > 0 ? (Double(value) / Double(total) * 100) : 0
    }
}

struct SuccessTrendChart: View {
    let submissions: [Submission]
    
    private var monthlyData: [(month: String, rate: Double)] {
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
            
            let stats = SuccessStats(from: monthSubs)
            
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM"
            
            data.append((formatter.string(from: month), stats.successRate))
        }
        
        return data
    }
    
    var body: some View {
        GeometryReader { geometry in
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(monthlyData, id: \.month) { item in
                    VStack {
                        if item.rate > 0 {
                            Text(String(format: "%.0f%%", item.rate))
                                .font(.avenirCaption2)
                                .foregroundColor(.green)
                        }
                        
                        RoundedRectangle(cornerRadius: 4)
                            .fill(item.rate > 0 ? Color.green : Color.secondary.opacity(0.1))
                            .frame(width: 20, height: CGFloat(item.rate) / 100 * 150)
                        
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
