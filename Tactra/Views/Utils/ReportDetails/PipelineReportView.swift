// Tactra/Views/Utils/ReportDetails/PipelineReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

struct PipelineReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]
    
    @State private var selectedTimeframe: Timeframe = .allTime
    @State private var showPercentage = true
    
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
    
    private let pipelineStages = [
        "submitted",
        "assistant read",
        "coverage done",
        "exec read",
        "discussing",
        "meeting set",
        "contract negotiations",
        "optioned"
    ]
    
    private var pipelineData: [(stage: String, count: Int, color: Color, percentage: Double)] {
        let total = Double(max(filteredSubmissions.count, 1))
        var data: [(String, Int, Color, Double)] = []
        
        for stage in pipelineStages {
            let count = filteredSubmissions.filter { $0.status?.lowercased() == stage }.count
            let percentage = (Double(count) / total) * 100
            let color = filteredSubmissions.first { $0.status?.lowercased() == stage }?.statusColor ?? .gray
            
            if count > 0 {
                data.append((stage.capitalized, count, color, percentage))
            }
        }
        
        return data
    }
    
    private var dropoffPoints: [DropoffPoint] {
        var points: [DropoffPoint] = []
        
        for i in 0..<pipelineData.count - 1 {
            let current = pipelineData[i]
            let next = pipelineData[i + 1]
            
            let dropoff = current.count > 0 ? ((Double(current.count) - Double(next.count)) / Double(current.count)) * 100 : 0
            points.append(DropoffPoint(
                fromStage: current.stage,
                toStage: next.stage,
                dropoffPercentage: dropoff,
                count: current.count - next.count
            ))
        }
        
        return points
    }
    
    private var conversionRates: [(String, Double)] {
        guard let firstCount = pipelineData.first?.count,
              firstCount > 0 else { return [] }
        
        return pipelineData.map { data in
            let rate = (Double(data.count) / Double(firstCount)) * 100
            return (data.stage, rate)
        }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Picker("Timeframe", selection: $selectedTimeframe) {
                        ForEach(Timeframe.allCases, id: \.self) { timeframe in
                            Text(timeframe.rawValue).tag(timeframe)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    
                    if pipelineData.isEmpty {
                        emptyStateView
                    } else {
                        pipelineFunnelView
                        conversionRatesView
                        dropoffAnalysisView
                        stageDetailsView
                        timeInPipelineView
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Pipeline Analysis")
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
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "arrow.triangle.branch")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            
            Text("No Pipeline Data")
                .font(.avenirTitle2)
                .bold()
            
            Text("Submissions will appear here as they progress through the pipeline")
                .font(.avenirBody)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
    
    private var pipelineFunnelView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Pipeline Funnel")
                .font(.avenirTitle2)
                .fontWeight(.bold)
            
            PipelineFunnelView(data: pipelineData, showPercentage: showPercentage)
                .frame(height: 300)
                .padding(.vertical)
            
            Toggle("Show Percentages", isOn: $showPercentage)
                .font(.avenirBody)
                .padding(.horizontal)
        }
        .padding(.horizontal)
    }
    
    private var conversionRatesView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Conversion Rates")
                .font(.avenirTitle2)
                .fontWeight(.bold)
            
            ForEach(conversionRates, id: \.0) { stage, rate in
                VStack(spacing: 4) {
                    HStack {
                        Text(stage)
                            .font(.avenirBody)
                        Spacer()
                        Text(String(format: "%.1f%%", rate))
                            .font(.avenirHeadline)
                            .foregroundColor(rate > 50 ? .green : .orange)
                    }
                    
                    let clampedRate = min(max(rate / 100, 0), 1.0)
                    ProgressView(value: clampedRate, total: 1.0)
                        .tint(rate > 50 ? .green : .orange)
                }
                .padding(.vertical, 4)
            }
        }
        .padding(.horizontal)
    }
    
    private var dropoffAnalysisView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Dropoff Analysis")
                .font(.avenirTitle2)
                .fontWeight(.bold)
            
            ForEach(dropoffPoints, id: \.fromStage) { point in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "arrow.down")
                            .foregroundColor(.red)
                        
                        Text("\(point.fromStage) → \(point.toStage)")
                            .font(.avenirHeadline)
                        
                        Spacer()
                        
                        Text(String(format: "%.1f%%", point.dropoffPercentage))
                            .font(.avenirHeadline)
                            .foregroundColor(.red)
                    }
                    
                    HStack {
                        Text("Lost: \(point.count) submissions")
                            .font(.avenirCaption)
                            .foregroundStyle(.secondary)
                        
                        Spacer()
                        
                        Text("Retained: \(String(format: "%.1f%%", 100 - point.dropoffPercentage))")
                            .font(.avenirCaption)
                            .foregroundColor(.green)
                    }
                    
                    let retentionRate = min(max((100 - point.dropoffPercentage) / 100, 0), 1.0)
                    ProgressView(value: retentionRate, total: 1.0)
                        .tint(.green)
                }
                .padding()
                .background(Color.secondary.opacity(0.05))
                .cornerRadius(12)
            }
        }
        .padding(.horizontal)
    }
    
    private var stageDetailsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Stage Details")
                .font(.avenirTitle2)
                .fontWeight(.bold)
            
            ForEach(pipelineData, id: \.stage) { stage in
                StageDetailCard(
                    stage: stage.stage,
                    count: stage.count,
                    color: stage.color,
                    percentage: stage.percentage,
                    submissions: submissionsInStage(stage.stage)
                )
            }
        }
        .padding(.horizontal)
    }
    
    private var timeInPipelineView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Average Time in Pipeline")
                .font(.avenirTitle2)
                .fontWeight(.bold)
            
            let avgTimes = averageTimePerStage()
            
            ForEach(avgTimes, id: \.stage) { stage, days in
                HStack {
                    Text(stage)
                        .font(.avenirBody)
                    Spacer()
                    Text("\(days) days")
                        .font(.avenirHeadline)
                    
                    if days > 30 {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundColor(.orange)
                            .font(.avenirCaption)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .padding(.horizontal)
    }
    
    private func submissionsInStage(_ stageName: String) -> [Submission] {
        filteredSubmissions.filter { $0.statusDisplayName == stageName }
    }
    
    private func averageTimePerStage() -> [(stage: String, days: Int)] {
        var results: [(String, Int)] = []
        
        for stage in pipelineStages {
            let stageSubs = filteredSubmissions.filter { $0.status?.lowercased() == stage }
            guard !stageSubs.isEmpty else { continue }
            
            // Time in pipeline = days from submission date to today
            let totalDays = stageSubs.compactMap { sub -> Int? in
                guard let submitted = sub.submittedDate else { return nil }
                return Calendar.current.dateComponents([.day], from: submitted, to: Date()).day
            }.reduce(0, +)
            
            let avgDays = stageSubs.count > 0 ? totalDays / stageSubs.count : 0
            results.append((stage.capitalized, avgDays))
        }
        
        return results
    }
}

struct DropoffPoint {
    let fromStage: String
    let toStage: String
    let dropoffPercentage: Double
    let count: Int
}

struct PipelineFunnelView: View {
    let data: [(stage: String, count: Int, color: Color, percentage: Double)]
    let showPercentage: Bool
    
    var maxCount: Int {
        max(data.map { $0.count }.max() ?? 1, 1)
    }
    
    var body: some View {
        GeometryReader { geometry in
            let availableWidth = max(geometry.size.width - 150, 100)
            let maxBarWidth = availableWidth
            
            VStack(spacing: 8) {
                ForEach(data, id: \.stage) { item in
                    let widthRatio = CGFloat(item.count) / CGFloat(maxCount)
                    let barWidth = min(max(20, availableWidth * widthRatio * 0.7), maxBarWidth)
                    
                    HStack {
                        Text(item.stage)
                            .font(.avenirCaption)
                            .frame(width: 100, alignment: .leading)
                        
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(item.color.opacity(0.3))
                                .frame(width: maxBarWidth, height: 30)
                            
                            RoundedRectangle(cornerRadius: 4)
                                .fill(item.color)
                                .frame(width: barWidth, height: 30)
                        }
                        
                        if showPercentage {
                            Text(String(format: "%.1f%%", item.percentage))
                                .font(.avenirCaption)
                                .foregroundColor(item.color)
                                .frame(width: 50, alignment: .trailing)
                        } else {
                            Text("\(item.count)")
                                .font(.avenirCaption)
                                .foregroundColor(item.color)
                                .frame(width: 50, alignment: .trailing)
                        }
                    }
                }
            }
        }
    }
}

struct StageDetailCard: View {
    let stage: String
    let count: Int
    let color: Color
    let percentage: Double
    let submissions: [Submission]
    
    @State private var isExpanded = false
    
    var body: some View {
        VStack(spacing: 8) {
            Button {
                withAnimation {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    Circle()
                        .fill(color)
                        .frame(width: 10, height: 10)
                    
                    Text(stage)
                        .font(.avenirHeadline)
                    
                    Spacer()
                    
                    Text("\(count)")
                        .font(.avenirHeadline)
                        .foregroundColor(color)
                    
                    Text(String(format: "(%.1f%%)", percentage))
                        .font(.avenirCaption)
                        .foregroundStyle(.secondary)
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.avenirCaption)
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)
            
            if isExpanded && !submissions.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(submissions.prefix(5)) { submission in
                        HStack {
                            Text(submission.script?.title ?? "Unknown")
                                .font(.avenirSubheadline)
                                .lineLimit(1)
                            
                            Spacer()
                            
                            if let date = submission.submittedDate {
                                Text(date, format: .dateTime.month().day())
                                    .font(.avenirCaption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        if submission.id != submissions.prefix(5).last?.id {
                            Divider()
                        }
                    }
                    
                    if submissions.count > 5 {
                        Text("+ \(submissions.count - 5) more...")
                            .font(.avenirCaption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.leading, 24)
                .padding(.top, 8)
            }
        }
        .padding()
        .background(color.opacity(0.05))
        .cornerRadius(8)
    }
}
