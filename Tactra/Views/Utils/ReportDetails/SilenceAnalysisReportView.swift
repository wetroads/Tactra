// Tactra/Views/Utils/ReportDetails/SilenceAnalysisReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

// Which recipients have never responded to anything — helps decide who to stop submitting to
struct SilenceAnalysisReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]
    @Query private var recipients: [Recipient]

    enum SortOption: String, CaseIterable {
        case mostSubmissions = "Most Submissions"
        case longestSilence = "Longest Silence"
        case mostRecent = "Most Recent"
    }

    @State private var sortOption: SortOption = .mostSubmissions

    // Recipients who have submissions but zero response notes across all of them
    private var silentRecipients: [(recipient: Recipient, subCount: Int, lastDate: Date?, daysSinceFirst: Int)] {
        recipients.compactMap { r -> (recipient: Recipient, subCount: Int, lastDate: Date?, daysSinceFirst: Int)? in
            let subs = submissions.filter { $0.recipient?.id == r.id && $0.isArchived != true }
            guard !subs.isEmpty else { return nil }

            // Has any submission from this recipient ever had a response note?
            let hasAnyResponse = subs.contains { sub in
                let notes = sub.notes ?? []
                return notes.contains { note in note.noteType == "response" }
            }
            guard !hasAnyResponse else { return nil }

            let lastDate = subs.compactMap { $0.submittedDate }.max()
            let firstDate = subs.compactMap { $0.submittedDate }.min() ?? Date()
            let days = Calendar.current.dateComponents([.day], from: firstDate, to: Date()).day ?? 0
            return (r, subs.count, lastDate, days)
        }
        .sorted { a, b in
            switch sortOption {
            case .mostSubmissions: return a.subCount > b.subCount
            case .longestSilence: return a.daysSinceFirst > b.daysSinceFirst
            case .mostRecent: return (a.lastDate ?? .distantPast) > (b.lastDate ?? .distantPast)
            }
        }
    }

    // Recipients who have responded at least once — for contrast
    private var responsiveCount: Int {
        recipients.filter { r in
            let subs = submissions.filter { $0.recipient?.id == r.id }
            return subs.contains { sub in (sub.notes ?? []).contains { $0.isResponseNote } }
        }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {

                    // Summary
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(title: "Never Responded", value: "\(silentRecipients.count)", icon: "speaker.slash.fill", color: .red)
                        StatCard(title: "Have Responded", value: "\(responsiveCount)", icon: "bubble.left.fill", color: .green)
                        StatCard(title: "Total Recipients", value: "\(recipients.count)", icon: "person.2.fill", color: .recipientGreen)
                        StatCard(title: "Silent Rate", value: {
                            guard !recipients.isEmpty else { return "—" }
                            return String(format: "%.0f%%", Double(silentRecipients.count) / Double(recipients.count) * 100)
                        }(), icon: "questionmark.circle.fill", color: .orange)
                    }
                    .padding(.horizontal)

                    // Sort
                    HStack {
                        Text("Sort by:").font(.avenirHeadline)
                        Picker("Sort", selection: $sortOption) {
                            ForEach(SortOption.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Spacer()
                    }
                    .padding(.horizontal)

                    if silentRecipients.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 60)).foregroundStyle(.green)
                            Text("All recipients have responded!").font(.avenirTitle2).bold()
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 60)
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Never Responded (\(silentRecipients.count))")
                                .font(.avenirTitle2).fontWeight(.bold).padding(.horizontal)

                            ForEach(silentRecipients, id: \.recipient.id) { item in
                                SilentRecipientRow(
                                    recipient: item.recipient,
                                    subCount: item.subCount,
                                    lastDate: item.lastDate,
                                    daysSinceFirst: item.daysSinceFirst
                                )
                                .padding(.horizontal)
                            }
                        }
                    }

                    // Insight
                    if silentRecipients.count > 3 {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "lightbulb.fill").foregroundColor(.dashboardGold)
                            Text("Consider whether to continue submitting to these \(silentRecipients.count) recipients. A pattern of silence often means material isn't reaching decision-makers.")
                                .font(.avenirCaption)
                        }
                        .padding()
                        .background(Color.dashboardGold.opacity(0.1))
                        .cornerRadius(10)
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Silence Analysis")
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

struct SilentRecipientRow: View {
    let recipient: Recipient
    let subCount: Int
    let lastDate: Date?
    let daysSinceFirst: Int

    var silenceRating: Color {
        if daysSinceFirst > 365 { return .red }
        if daysSinceFirst > 180 { return .orange }
        return .yellow
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(recipient.name ?? "Unknown")
                    .font(.avenirHeadline).foregroundColor(.recipientGreen)
                if let company = recipient.company, !company.isEmpty {
                    Text(company).font(.avenirCaption).foregroundStyle(.secondary)
                }
                HStack(spacing: 4) {
                    Text("\(subCount) submission\(subCount == 1 ? "" : "s")")
                        .font(.avenirCaption2).foregroundStyle(.secondary)
                    if let d = lastDate {
                        Text("· last: \(d.formatted(date: .abbreviated, time: .omitted))")
                            .font(.avenirCaption2).foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(daysSinceFirst)d")
                    .font(.avenirHeadline).foregroundColor(silenceRating)
                Text("no reply").font(.avenirCaption2).foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(10)
    }
}
