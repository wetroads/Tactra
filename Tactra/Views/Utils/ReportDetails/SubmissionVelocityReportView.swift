// Tactra/Views/Utils/ReportDetails/SubmissionVelocityReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

// Are you submitting more or less than before? Tracks your output momentum.
struct SubmissionVelocityReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]

    private let calendar = Calendar.current

    // Monthly counts for the last 24 months
    private var monthlyData: [(label: String, month: Date, count: Int)] {
        let now = Date()
        return (0..<24).reversed().map { i in
            let month = calendar.date(byAdding: .month, value: -i, to: now) ?? now
            let next = calendar.date(byAdding: .month, value: 1, to: month) ?? month
            let count = submissions.filter {
                guard let d = $0.submittedDate else { return false }
                return d >= month && d < next
            }.count
            let fmt = DateFormatter()
            fmt.dateFormat = i == 0 ? "MMM yyyy" : "MMM"
            return (fmt.string(from: month), month, count)
        }
    }

    private var last3Months: Double {
        let recent = monthlyData.suffix(3).map { Double($0.count) }
        return recent.isEmpty ? 0 : recent.reduce(0,+) / Double(recent.count)
    }

    private var prior3Months: Double {
        let slice = Array(monthlyData.suffix(6).prefix(3)).map { Double($0.count) }
        return slice.isEmpty ? 0 : slice.reduce(0,+) / Double(slice.count)
    }

    private var velocityTrend: (label: String, color: Color, icon: String) {
        let diff = last3Months - prior3Months
        if diff > 1 { return ("Accelerating ↑", .green, "arrow.up.right.circle.fill") }
        if diff < -1 { return ("Slowing ↓", .red, "arrow.down.right.circle.fill") }
        return ("Steady →", .orange, "minus.circle.fill")
    }

    // Best and worst months
    private var bestMonth: (label: String, count: Int)? {
        monthlyData.max { $0.count < $1.count }.map { ($0.label, $0.count) }
    }
    private var totalThisYear: Int {
        let start = calendar.date(from: calendar.dateComponents([.year], from: Date())) ?? Date()
        return submissions.filter { ($0.submittedDate ?? .distantPast) >= start }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {

                    // Trend header
                    let trend = velocityTrend
                    HStack(spacing: 16) {
                        Image(systemName: trend.icon)
                            .font(.system(size: 40))
                            .foregroundColor(trend.color)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(trend.label).font(.avenirTitle2).fontWeight(.bold).foregroundColor(trend.color)
                            Text("Avg \(String(format: "%.1f", last3Months))/mo last 3 months vs \(String(format: "%.1f", prior3Months))/mo prior")
                                .font(.avenirCaption).foregroundStyle(.secondary)
                        }
                    }
                    .padding()
                    .background(trend.color.opacity(0.08))
                    .cornerRadius(12)
                    .padding(.horizontal)

                    // Stats
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(title: "This Year", value: "\(totalThisYear)", icon: "calendar", color: .dashboardGold)
                        StatCard(title: "Avg / Month", value: String(format: "%.1f", last3Months), icon: "chart.bar.fill", color: .blue)
                        StatCard(title: "Best Month", value: bestMonth.map { "\($0.count)" } ?? "—", icon: "crown.fill", color: .yellow)
                        StatCard(title: "Total", value: "\(submissions.count)", icon: "tray.full", color: .scriptBlue)
                    }
                    .padding(.horizontal)

                    // 24-month bar chart
                    VStack(alignment: .leading, spacing: 12) {
                        Text("24-Month History").font(.avenirTitle2).fontWeight(.bold)
                        let maxCount = monthlyData.map { $0.count }.max() ?? 1
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .bottom, spacing: 8) {
                                ForEach(monthlyData, id: \.label) { item in
                                    VStack(spacing: 4) {
                                        if item.count > 0 {
                                            Text("\(item.count)").font(.system(size: 9)).fontWeight(.bold)
                                        }
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(item.count > 0 ? Color.scriptBlue : Color.secondary.opacity(0.1))
                                            .frame(width: 22, height: max(4, CGFloat(item.count) / CGFloat(maxCount) * 100))
                                        Text(item.label)
                                            .font(.system(size: 8))
                                            .rotationEffect(.degrees(-45))
                                            .frame(width: 36)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                        .frame(height: 140)
                    }
                    .padding(.horizontal)

                    // Quarter comparison
                    let quarters = buildQuarterComparison()
                    if !quarters.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Quarter Comparison").font(.avenirTitle2).fontWeight(.bold)
                            ForEach(quarters, id: \.label) { q in
                                HStack {
                                    Text(q.label).font(.avenirHeadline)
                                    Spacer()
                                    Text("\(q.count)").font(.avenirHeadline).foregroundColor(.scriptBlue)
                                    Text("submissions").font(.avenirCaption).foregroundStyle(.secondary)
                                }
                                .padding(10).background(Color.secondary.opacity(0.05)).cornerRadius(8)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Submission Velocity")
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

    private func buildQuarterComparison() -> [(label: String, count: Int)] {
        let now = Date()
        var result: [(String, Int)] = []
        for i in 0..<4 {
            let quarterStart = calendar.date(byAdding: .month, value: -(i * 3 + 2), to: now) ?? now
            let quarterEnd = calendar.date(byAdding: .month, value: 1, to: calendar.date(byAdding: .month, value: -(i * 3), to: now) ?? now) ?? now
            let count = submissions.filter {
                guard let d = $0.submittedDate else { return false }
                return d >= quarterStart && d < quarterEnd
            }.count
            let label = i == 0 ? "This Quarter" : "\(i * 3)–\((i + 1) * 3) months ago"
            result.append((label, count))
        }
        return result
    }
}
