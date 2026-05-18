// TactraMac/Views/Settings/MacReportsView.swift — 27 Mar 2026 mac a4
import SwiftUI
import SwiftData

struct MacReportsView: View {
    @Query(filter: #Predicate<Submission> { $0.isArchived != true }) private var submissions: [Submission]
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @State private var selectedType: Report.ReportType? = nil
    @State private var showingUpgrade = false

    private var isReadOnly: Bool { subscriptionManager.currentTier < .allPlatforms }

    var body: some View {
        ScrollView {
            if isReadOnly {
                VStack(spacing: 20) {
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 56))
                        .foregroundColor(.dashboardGold.opacity(0.5))
                    Text("Reports")
                        .font(.avenirTitle)
                        .foregroundColor(.primary)
                    Text("Upgrade to All Platforms to unlock detailed reports on your submission activity.")
                        .font(.avenirBody)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                    Button("Upgrade") { showingUpgrade = true }
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24).padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.dashboardGold))
                        .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.vertical, 80)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 16)], spacing: 16) {
                    ForEach(Report.all) { report in
                        Button { selectedType = report.type } label: {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 12) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(report.color.opacity(0.15))
                                            .frame(width: 44, height: 44)
                                        Image(systemName: report.icon)
                                            .font(.title3)
                                            .foregroundColor(report.color)
                                    }
                                    Text(report.title)
                                        .font(.avenirHeadline)
                                        .foregroundColor(.primary)
                                        .lineLimit(2)
                                }
                                Text(report.description)
                                    .font(.avenirCaption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(3)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color(nsColor: .windowBackgroundColor).opacity(0.6))
                                    .overlay(RoundedRectangle(cornerRadius: 14)
                                        .stroke(Color.white.opacity(0.08), lineWidth: 1))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(24)
            }
        }
        .navigationTitle("Reports")
        .sheet(item: $selectedType) { type in
            MacReportDetailView(type: type, submissions: submissions)
        }
        .sheet(isPresented: $showingUpgrade) {
            MacAllPlatformsUpgradeView().environmentObject(subscriptionManager)
        }
    }
}

// MARK: - Report Detail

struct MacReportDetailView: View {
    let type: Report.ReportType
    let submissions: [Submission]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                switch type {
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
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.font(.avenirBody)
                }
            }
        }
        .frame(minWidth: 800, idealWidth: 900, minHeight: 600)
    }
}

extension Report.ReportType: Identifiable {
    public var id: String { rawValue }
}
