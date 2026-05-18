// Tactra/Views/Reports/ReportsView.swift — 10 Mar 2026 a2
import SwiftUI
import SwiftData

struct ReportsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedReport: Report?
    @State private var searchText = ""

    var filteredReports: [Report] {
        if searchText.isEmpty { return Report.all }
        return Report.all.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.description.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List(filteredReports) { report in
                Button {
                    selectedReport = report
                } label: {
                    HStack(spacing: 16) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(report.color.opacity(0.2))
                                .frame(width: 50, height: 50)
                            Image(systemName: report.icon)
                                .font(.title2)
                                .foregroundColor(report.color)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(report.title).font(.avenirHeadline).foregroundColor(.primary)
                            Text(report.description).font(.avenirCaption).foregroundColor(.secondary).lineLimit(2)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
            }
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search reports...")
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 2) {
                        Text("Reports")
                            .font(.avenirLargeTitle)
                            .foregroundColor(.dashboardGold)
                        Rectangle()
                            .fill(LinearGradient(colors: [.clear, .dashboardGold, .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(height: 1)
                            .padding(.horizontal, 8)
                    }
                }
            }
            .sheet(item: $selectedReport) { report in
                switch report.type {
                case .submissionSummary:  SubmissionSummaryReportView()
                case .scriptPerformance:  ScriptPerformanceReportView()
                case .recipientActivity:  RecipientActivityReportView()
                case .timeline:           TimelineReportView()
                case .pipeline:           PipelineReportView()
                case .successRate:        SuccessRateReportView()
                case .responseTime:       ResponseTimeReportView()
                case .followUpAnalysis:   FollowUpAnalysisReportView()
                case .silenceAnalysis:    SilenceAnalysisReportView()
                case .submissionVelocity: SubmissionVelocityReportView()
                case .bestTimeToSubmit:   BestTimeToSubmitReportView()
                case .coverageRate:       CoverageRateReportView()
                case .draftHistory:       DraftHistoryReportView()
                case .export:             ExportReportView()
                }
            }
        }
    }
}
