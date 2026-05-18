// Tactra/Views/Utils/ReportDetails/CoverageRateReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

// What % of submissions make it past "submitted" into any active read stage.
// Industry benchmark is roughly 15–20%.
struct CoverageRateReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]
    @Query private var scripts: [Script]
    @Query private var recipients: [Recipient]

    @State private var selectedDateRange: DateRange = .allTime

    enum DateRange: String, CaseIterable {
        case allTime = "All Time"
        case thisYear = "This Year"
        case last90Days = "Last 90 Days"
    }

    // Stages that mean "got past the door"
    private let readStages = ["assistant read", "coverage done", "exec read", "discussing", "meeting set", "negotiating", "call", "optioned"]
    private let terminalStages = ["passed", "the silent no"]

    private var filtered: [Submission] {
        let cal = Calendar.current; let now = Date()
        switch selectedDateRange {
        case .allTime: return Array(submissions)
        case .thisYear:
            let start = cal.date(from: cal.dateComponents([.year], from: now)) ?? now
            return submissions.filter { ($0.submittedDate ?? .distantPast) >= start }
        case .last90Days:
            let cut = cal.date(byAdding: .day, value: -90, to: now) ?? now
            return submissions.filter { ($0.submittedDate ?? .distantPast) >= cut }
        }
    }

    private var stats: (total: Int, read: Int, coverageRate: Double, passRate: Double, silentRate: Double) {
        let total = filtered.count
        let read = filtered.filter { readStages.contains($0.status?.lowercased() ?? "") }.count
        let passed = filtered.filter { $0.status?.lowercased() == "passed" }.count
        let silent = filtered.filter { $0.status?.lowercased() == "the silent no" }.count
        let rate = total > 0 ? Double(read) / Double(total) * 100 : 0
        let passRate = total > 0 ? Double(passed) / Double(total) * 100 : 0
        let silentRate = total > 0 ? Double(silent) / Double(total) * 100 : 0
        return (total, read, rate, passRate, silentRate)
    }

    // Per-script coverage rates
    private var byScript: [(title: String, total: Int, read: Int, rate: Double)] {
        scripts.compactMap { script in
            let subs = filtered.filter { $0.script?.id == script.id }
            guard subs.count >= 2 else { return nil }
            let read = subs.filter { readStages.contains($0.status?.lowercased() ?? "") }.count
            let rate = Double(read) / Double(subs.count) * 100
            return (script.title ?? "Untitled", subs.count, read, rate)
        }.sorted { $0.rate > $1.rate }
    }

    // Per-recipient coverage rates
    private var byRecipient: [(name: String, total: Int, read: Int, rate: Double)] {
        recipients.compactMap { r in
            let subs = filtered.filter { $0.recipient?.id == r.id }
            guard subs.count >= 2 else { return nil }
            let read = subs.filter { readStages.contains($0.status?.lowercased() ?? "") }.count
            let rate = Double(read) / Double(subs.count) * 100
            return (r.name ?? "Unknown", subs.count, read, rate)
        }.sorted { $0.rate > $1.rate }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {

                    Picker("Date Range", selection: $selectedDateRange) {
                        ForEach(DateRange.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    let s = stats

                    // Big coverage rate gauge
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Overall Coverage Rate").font(.avenirTitle2).fontWeight(.bold)

                        HStack(spacing: 24) {
                            ZStack {
                                Circle().stroke(Color.blue.opacity(0.2), lineWidth: 14).frame(width: 110, height: 110)
                                Circle()
                                    .trim(from: 0, to: CGFloat(s.coverageRate / 100))
                                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                    .frame(width: 110, height: 110)
                                VStack(spacing: 1) {
                                    Text(String(format: "%.0f%%", s.coverageRate))
                                        .font(.title).fontWeight(.bold).foregroundColor(.blue)
                                    Text("coverage").font(.caption2).foregroundStyle(.secondary)
                                }
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Circle().fill(Color.blue).frame(width: 8, height: 8)
                                    Text("Got read: \(s.read)").font(.avenirBody)
                                }
                                HStack {
                                    Circle().fill(Color.red).frame(width: 8, height: 8)
                                    Text("Passed: \(String(format: "%.0f%%", s.passRate))").font(.avenirBody)
                                }
                                HStack {
                                    Circle().fill(Color.gray).frame(width: 8, height: 8)
                                    Text("Silent no: \(String(format: "%.0f%%", s.silentRate))").font(.avenirBody)
                                }
                                Divider()
                                Text("Industry avg: ~15–20%")
                                    .font(.avenirCaption).foregroundStyle(.secondary)
                            }
                        }

                        // Benchmark comparison
                        let benchmark = 17.5
                        HStack(spacing: 8) {
                            Image(systemName: s.coverageRate >= benchmark ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                                .foregroundColor(s.coverageRate >= benchmark ? .green : .orange)
                            Text(s.coverageRate >= benchmark
                                ? String(format: "Your coverage rate is %.0f%% above industry average", s.coverageRate - benchmark)
                                : String(format: "Your coverage rate is %.0f%% below industry average", benchmark - s.coverageRate))
                                .font(.avenirCaption)
                        }
                        .padding(10)
                        .background((s.coverageRate >= benchmark ? Color.green : Color.orange).opacity(0.1))
                        .cornerRadius(8)
                    }
                    .padding()
                    .background(Color.secondary.opacity(0.04))
                    .cornerRadius(12)
                    .padding(.horizontal)

                    // By script
                    if !byScript.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Coverage by Script").font(.avenirTitle2).fontWeight(.bold)
                            ForEach(byScript, id: \.title) { item in
                                CoverageRow(name: item.title, total: item.total, read: item.read, rate: item.rate, color: .scriptBlue)
                            }
                        }
                        .padding(.horizontal)
                    }

                    // By recipient
                    if !byRecipient.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Coverage by Recipient").font(.avenirTitle2).fontWeight(.bold)
                            ForEach(byRecipient.prefix(10), id: \.name) { item in
                                CoverageRow(name: item.name, total: item.total, read: item.read, rate: item.rate, color: .recipientGreen)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Coverage Rate")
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

private struct CoverageRow: View {
    let name: String
    let total: Int
    let read: Int
    let rate: Double
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(name).font(.avenirHeadline).lineLimit(1).foregroundColor(color)
                Spacer()
                Text(String(format: "%.0f%%", rate))
                    .font(.avenirHeadline)
                    .foregroundColor(rate >= 17.5 ? .green : rate > 0 ? .orange : .secondary)
                Text("(\(read)/\(total))").font(.avenirCaption).foregroundStyle(.secondary)
            }
            ProgressView(value: rate / 100).tint(rate >= 17.5 ? .green : .orange)
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(8)
    }
}
