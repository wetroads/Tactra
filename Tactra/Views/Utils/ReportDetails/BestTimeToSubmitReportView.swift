// Tactra/Views/Utils/ReportDetails/BestTimeToSubmitReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

// Do submissions sent in certain months get more positive outcomes?
// Compares submission month against eventual status outcome.
struct BestTimeToSubmitReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]

    private let successStatuses = ["optioned", "meeting set", "negotiating", "call", "discussing"]
    private let monthNames = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]

    private struct MonthStats: Identifiable {
        let id = UUID()
        let month: Int          // 1-12
        let name: String
        let total: Int
        let successful: Int
        let responseLogged: Int
        var successRate: Double { total > 0 ? Double(successful) / Double(total) * 100 : 0 }
        var responseRate: Double { total > 0 ? Double(responseLogged) / Double(total) * 100 : 0 }
    }

    private var monthlyStats: [MonthStats] {
        (1...12).map { month in
            let subs = submissions.filter {
                guard let d = $0.submittedDate else { return false }
                return Calendar.current.component(.month, from: d) == month
            }
            let successful = subs.filter { successStatuses.contains($0.status?.lowercased() ?? "") }.count
            let responseLogged = subs.filter { sub in !(sub.notes ?? []).filter { $0.noteType == "response" }.isEmpty }.count
            return MonthStats(month: month, name: monthNames[month - 1], total: subs.count, successful: successful, responseLogged: responseLogged)
        }
    }

    private var bestSuccessMonth: MonthStats? {
        monthlyStats.filter { $0.total >= 2 }.max { $0.successRate < $1.successRate }
    }
    private var bestVolumeMonth: MonthStats? {
        monthlyStats.max { $0.total < $1.total }
    }
    private var worstSuccessMonth: MonthStats? {
        monthlyStats.filter { $0.total >= 2 && $0.successful == 0 }.max { $0.total < $1.total }
    }

    @State private var showingSuccessRate = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {

                    // Toggle: success rate vs volume
                    Picker("View", selection: $showingSuccessRate) {
                        Text("Success Rate").tag(true)
                        Text("Volume").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    // Bar chart by month
                    VStack(alignment: .leading, spacing: 12) {
                        Text(showingSuccessRate ? "Success Rate by Month Submitted" : "Volume by Month Submitted")
                            .font(.avenirTitle2).fontWeight(.bold)

                        let maxVal = showingSuccessRate
                            ? (monthlyStats.map { $0.successRate }.max() ?? 100)
                            : Double(monthlyStats.map { $0.total }.max() ?? 1)

                        HStack(alignment: .bottom, spacing: 8) {
                            ForEach(monthlyStats) { stat in
                                let val = showingSuccessRate ? stat.successRate : Double(stat.total)
                                let height = maxVal > 0 ? CGFloat(val / maxVal) * 100 : 0
                                let color: Color = showingSuccessRate
                                    ? (stat.successRate > 30 ? .green : stat.successRate > 10 ? .orange : .red.opacity(0.6))
                                    : .scriptBlue

                                VStack(spacing: 4) {
                                    if val > 0 {
                                        Text(showingSuccessRate ? String(format: "%.0f%%", val) : "\(Int(val))")
                                            .font(.system(size: 8)).fontWeight(.bold).foregroundColor(color)
                                    }
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(stat.total > 0 ? color : Color.secondary.opacity(0.1))
                                        .frame(width: 22, height: max(4, height))
                                    Text(stat.name).font(.system(size: 9))
                                }
                            }
                        }
                        .frame(height: 130)
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal)

                    // Key insights
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Key Insights").font(.avenirTitle2).fontWeight(.bold)

                        if let best = bestSuccessMonth {
                            InsightCard(
                                icon: "crown.fill", iconColor: .yellow,
                                title: "Best Month to Submit",
                                detail: "\(best.name) — \(String(format: "%.0f%%", best.successRate)) success rate (\(best.successful) of \(best.total))"
                            )
                        }

                        if let vol = bestVolumeMonth, vol.total > 0 {
                            InsightCard(
                                icon: "chart.bar.fill", iconColor: .scriptBlue,
                                title: "Highest Activity Month",
                                detail: "\(vol.name) — \(vol.total) submission\(vol.total == 1 ? "" : "s")"
                            )
                        }

                        if let worst = worstSuccessMonth {
                            InsightCard(
                                icon: "exclamationmark.triangle.fill", iconColor: .orange,
                                title: "No Successes Yet",
                                detail: "\(worst.name) has \(worst.total) submission\(worst.total == 1 ? "" : "s") with 0 positive outcomes"
                            )
                        }

                        // Industry pattern note
                        InsightCard(
                            icon: "info.circle.fill", iconColor: .blue,
                            title: "Industry Pattern",
                            detail: "Hollywood reads tend to peak Jan–Apr and Sep–Oct. Summer and holiday periods (Jun–Jul, Nov–Dec) are traditionally slower."
                        )
                    }
                    .padding(.horizontal)

                    // Full table
                    VStack(alignment: .leading, spacing: 8) {
                        Text("All Months").font(.avenirTitle2).fontWeight(.bold)
                        ForEach(monthlyStats) { stat in
                            HStack {
                                Text(stat.name).font(.avenirHeadline).frame(width: 36, alignment: .leading)
                                Text("\(stat.total) sub\(stat.total == 1 ? "" : "s")")
                                    .font(.avenirCaption).foregroundStyle(.secondary).frame(width: 60, alignment: .leading)
                                Spacer()
                                if stat.total > 0 {
                                    Text(String(format: "%.0f%% success", stat.successRate))
                                        .font(.avenirCaption)
                                        .foregroundColor(stat.successRate > 30 ? .green : stat.successRate > 0 ? .orange : .secondary)
                                } else {
                                    Text("no data").font(.avenirCaption).foregroundStyle(.secondary)
                                }
                            }
                            .padding(8).background(Color.secondary.opacity(0.04)).cornerRadius(6)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Best Time to Submit")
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
        }
    }
}

private struct InsightCard: View {
    let icon: String
    let iconColor: Color
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).foregroundColor(iconColor).frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.avenirHeadline)
                Text(detail).font(.avenirCaption).foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(10)
    }
}
