// Tactra/Views/Utils/ReportDetails/SubmissionSummaryReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

struct SubmissionSummaryReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]
    @Query private var recipients: [Recipient]
    @Query private var scripts: [Script]
    
    private var totalSubmissions: Int { submissions.count }
    
    private var submissionsByStatus: [(String, Int, Double, Color)] {
        let grouped = Dictionary(grouping: submissions, by: { $0.statusDisplayName })
        let total = Double(totalSubmissions)
        
        return grouped.map { status, subs in
            let count = subs.count
            let percentage = total > 0 ? (Double(count) / total * 100) : 0
            let color = subs.first?.statusColor ?? .gray
            return (status, count, percentage, color)
        }.sorted { $0.1 > $1.1 }
    }
    
    private var submissionsByMethod: (email: Int, hardCopy: Int) {
        let email = submissions.filter { $0.method == "email" }.count
        let hardCopy = submissions.filter { $0.method == "hard copy" }.count
        return (email, hardCopy)
    }
    
    private var submissionsByMonth: [(String, Int)] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yyyy"
        
        let grouped = Dictionary(grouping: submissions) { submission in
            formatter.string(from: submission.submittedDate ?? Date())
        }
        
        return grouped.map { (month, subs) in
            (month, subs.count)
        }.sorted { $0.0 < $1.0 }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // Summary Cards
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Overview")
                            .font(.avenirTitle2)
                            .fontWeight(.bold)
                        
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            StatCard(
                                title: "Total Submissions",
                                value: "\(totalSubmissions)",
                                icon: "tray.full",
                                color: .dashboardGold
                            )
                            
                            StatCard(
                                title: "Total Scripts",
                                value: "\(scripts.count)",
                                icon: "doc.text",
                                color: .scriptBlue
                            )
                            
                            StatCard(
                                title: "Total Recipients",
                                value: "\(recipients.count)",
                                icon: "person.2",
                                color: .recipientGreen
                            )
                            
                            StatCard(
                                title: "Active",
                                value: "\(submissions.filter { $0.status?.lowercased() != "passed" && $0.status?.lowercased() != "the silent no" }.count)",
                                icon: "chart.line.uptrend.xyaxis",
                                color: .green
                            )
                        }
                    }
                    .padding(.horizontal)
                    
                    // Method Breakdown
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Submission Methods")
                            .font(.avenirTitle2)
                            .fontWeight(.bold)
                        
                        HStack(spacing: 16) {
                            MethodCard(
                                method: "Email",
                                count: submissionsByMethod.email,
                                icon: "envelope.fill",
                                color: .blue,
                                total: totalSubmissions
                            )
                            
                            MethodCard(
                                method: "Hard Copy",
                                count: submissionsByMethod.hardCopy,
                                icon: "doc.fill",
                                color: .brown,
                                total: totalSubmissions
                            )
                        }
                    }
                    .padding(.horizontal)
                    
                    // Status Breakdown
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Status Breakdown")
                            .font(.avenirTitle2)
                            .fontWeight(.bold)
                        
                        VStack(spacing: 12) {
                            ForEach(submissionsByStatus, id: \.0) { status, count, percentage, color in
                                VStack(spacing: 4) {
                                    HStack {
                                        Circle()
                                            .fill(color)
                                            .frame(width: 8, height: 8)
                                        
                                        Text(status)
                                            .font(.avenirBody)
                                        
                                        Spacer()
                                        
                                        Text("\(count)")
                                            .font(.avenirHeadline)
                                            .foregroundColor(color)
                                        
                                        Text(String(format: "(%.0f%%)", percentage))
                                            .font(.avenirCaption)
                                            .foregroundStyle(.secondary)
                                    }
                                    
                                    ProgressView(value: percentage, total: 100)
                                        .tint(color)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    // Monthly Trend
                    if !submissionsByMonth.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Monthly Trend")
                                .font(.avenirTitle2)
                                .fontWeight(.bold)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                let maxCount = submissionsByMonth.map { $0.1 }.max() ?? 1
                                HStack(alignment: .bottom, spacing: 12) {
                                    ForEach(submissionsByMonth, id: \.0) { month, count in
                                        VStack {
                                            Text("\(count)")
                                                .font(.avenirCaption)
                                                .fontWeight(.bold)
                                            
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(Color.dashboardGold)
                                                .frame(width: 30, height: CGFloat(count) / CGFloat(maxCount) * 100)
                                            
                                            Text(month)
                                                .font(.avenirCaption2)
                                                .rotationEffect(.degrees(-45))
                                                .frame(width: 50)
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                            .frame(height: 150)
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Submission Summary")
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
}

struct MethodCard: View {
    let method: String
    let count: Int
    let icon: String
    let color: Color
    let total: Int
    
    var percentage: Double {
        total > 0 ? (Double(count) / Double(total) * 100) : 0
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                
                Spacer()
                
                Text("\(count)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(color)
            }
            
            Text(method)
                .font(.avenirHeadline)
            
            Text(String(format: "%.0f%% of total", percentage))
                .font(.avenirCaption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}
