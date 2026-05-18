// Tactra/Views/Utils/ReportDetails/RecipientActivityReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData

struct RecipientActivityReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var recipients: [Recipient]
    @Query private var submissions: [Submission]
    
    @State private var selectedRecipient: Recipient?
    @State private var sortBy: SortOption = .submissions
    @State private var dateRange: DateRange = .allTime
    
    enum SortOption: String, CaseIterable {
        case submissions = "Most Submissions"
        case responseRate = "Best Response Rate"
        case recentlyActive = "Recently Active"
    }
    
    enum DateRange: String, CaseIterable {
        case allTime = "All Time"
        case thisYear = "This Year"
        case last30Days = "Last 30 Days"
        case last90Days = "Last 90 Days"
        
        var startDate: Date? {
            let calendar = Calendar.current
            let now = Date()
            
            switch self {
            case .allTime:
                return nil
            case .thisYear:
                return calendar.date(from: calendar.dateComponents([.year], from: now))
            case .last30Days:
                return calendar.date(byAdding: .day, value: -30, to: now)
            case .last90Days:
                return calendar.date(byAdding: .day, value: -90, to: now)
            }
        }
    }
    
    private var filteredSubmissions: [Submission] {
        guard let startDate = dateRange.startDate else { return submissions }
        return submissions.filter { ($0.submittedDate ?? .distantPast) >= startDate }
    }
    
    private var recipientActivityData: [(recipient: Recipient, stats: RecipientStats)] {
        recipients.map { recipient in
            let recipientSubs = filteredSubmissions.filter { $0.recipient?.id == recipient.id }
            let stats = RecipientStats(
                totalSubmissions: recipientSubs.count,
                responded: recipientSubs.filter { $0.status?.lowercased() != "submitted" && $0.status?.lowercased() != "the silent no" }.count,
                positive: recipientSubs.filter { $0.status?.lowercased() == "optioned" || $0.status?.lowercased() == "meeting set" || $0.status?.lowercased() == "negotiating" || $0.status?.lowercased() == "call" }.count,
                lastSubmission: recipientSubs.sorted { ($0.submittedDate ?? .distantPast) > ($1.submittedDate ?? .distantPast) }.first?.submittedDate,
                scripts: Set(recipientSubs.compactMap { $0.script?.id }).count
            )
            return (recipient, stats)
        }
        .filter { $0.stats.totalSubmissions > 0 }
        .sorted { first, second in
            switch sortBy {
            case .submissions:
                return first.stats.totalSubmissions > second.stats.totalSubmissions
            case .responseRate:
                return first.stats.responseRate > second.stats.responseRate
            case .recentlyActive:
                return (first.stats.lastSubmission ?? .distantPast) > (second.stats.lastSubmission ?? .distantPast)
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // Header with filters
                    VStack(spacing: 12) {
                        // Date Range Picker
                        Picker("Date Range", selection: $dateRange) {
                            ForEach(DateRange.allCases, id: \.self) { range in
                                Text(range.rawValue).tag(range)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal)
                        
                        // Sort Picker
                        HStack {
                            Text("Sort by:")
                                .font(.avenirHeadline)
                            
                            Picker("Sort", selection: $sortBy) {
                                ForEach(SortOption.allCases, id: \.self) { option in
                                    Text(option.rawValue).tag(option)
                                }
                            }
                            .pickerStyle(.menu)
                            
                            Spacer()
                        }
                        .padding(.horizontal)
                    }
                    
                    // Summary Stats
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(
                            title: "Active Recipients",
                            value: "\(recipientActivityData.count)",
                            icon: "person.2.fill",
                            color: .recipientGreen
                        )
                        
                        StatCard(
                            title: "Total Submissions",
                            value: "\(recipientActivityData.reduce(0) { $0 + $1.stats.totalSubmissions })",
                            icon: "tray.full",
                            color: .dashboardGold
                        )
                        
                        StatCard(
                            title: "Avg Response Rate",
                            value: String(format: "%.0f%%", averageResponseRate),
                            icon: "arrow.triangle.2.circlepath",
                            color: .blue
                        )
                        
                        StatCard(
                            title: "Avg Scripts/Recipient",
                            value: String(format: "%.1f", averageScriptsPerRecipient),
                            icon: "doc.text",
                            color: .scriptBlue
                        )
                    }
                    .padding(.horizontal)
                    
                    // Recipient List
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Recipient Activity")
                            .font(.avenirTitle2)
                            .fontWeight(.bold)
                            .padding(.horizontal)
                        
                        ForEach(recipientActivityData, id: \.recipient.id) { item in
                            Button {
                                selectedRecipient = item.recipient
                            } label: {
                                RecipientActivityRow(
                                    recipient: item.recipient,
                                    stats: item.stats
                                )
                            }
                            .buttonStyle(.plain)
                            
                            if item.recipient.id != recipientActivityData.last?.recipient.id {
                                Divider()
                                    .padding(.horizontal)
                            }
                        }
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Recipient Activity")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.font(.avenirBody)
                }
                #else
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.font(.avenirBody)
                }
                #endif
            }
            .navigationDestination(item: $selectedRecipient) { recipient in
                RecipientDetailReportView(recipient: recipient)
            }
        }
    }
    
    private var averageResponseRate: Double {
        let total = recipientActivityData.reduce(0) { $0 + $1.stats.responseRate }
        return recipientActivityData.count > 0 ? total / Double(recipientActivityData.count) : 0
    }
    
    private var averageScriptsPerRecipient: Double {
        let total = recipientActivityData.reduce(0) { $0 + Double($1.stats.scripts) }
        return recipientActivityData.count > 0 ? total / Double(recipientActivityData.count) : 0
    }
}

struct RecipientStats {
    let totalSubmissions: Int
    let responded: Int
    let positive: Int
    let lastSubmission: Date?
    let scripts: Int
    
    var responseRate: Double {
        totalSubmissions > 0 ? (Double(responded) / Double(totalSubmissions) * 100) : 0
    }
    
    var positiveRate: Double {
        totalSubmissions > 0 ? (Double(positive) / Double(totalSubmissions) * 100) : 0
    }
    
    var averageResponseTime: Int? {
        // This would need actual response date tracking
        return nil
    }
}

struct RecipientActivityRow: View {
    let recipient: Recipient
    let stats: RecipientStats
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(recipient.name ?? "Unknown")
                        .font(.avenirHeadline)
                        .foregroundColor(.recipientGreen)
                    
                    if let company = recipient.company, !company.isEmpty {
                        Text(company)
                            .font(.avenirCaption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Spacer()
                
                if recipient.type == "contact" {
                    Image(systemName: "person.crop.square")
                        .font(.avenirCaption)
                        .foregroundStyle(.blue)
                }
            }
            
            // Stats Row
            HStack(spacing: 16) {
                // Submissions
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(stats.totalSubmissions)")
                        .font(.avenirHeadline)
                    Text("Submissions")
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                }
                
                Divider()
                    .frame(height: 20)
                
                // Response Rate
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(format: "%.0f%%", stats.responseRate))
                        .font(.avenirHeadline)
                        .foregroundColor(stats.responseRate > 50 ? .green : .orange)
                    Text("Response")
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                }
                
                Divider()
                    .frame(height: 20)
                
                // Scripts
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(stats.scripts)")
                        .font(.avenirHeadline)
                    Text("Scripts")
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                if let lastDate = stats.lastSubmission {
                    Text(lastDate, format: .dateTime.month().day())
                        .font(.avenirCaption2)
                        .foregroundStyle(.tertiary)
                }
            }
            
            // Progress bars
            VStack(spacing: 4) {
                // Response rate bar
                HStack {
                    Text("Response")
                        .font(.avenirCaption2)
                        .frame(width: 60, alignment: .leading)
                    
                    ProgressView(value: stats.responseRate, total: 100)
                        .tint(.blue)
                    
                    Text(String(format: "%.0f%%", stats.responseRate))
                        .font(.avenirCaption2)
                        .frame(width: 40, alignment: .trailing)
                }
                
                // Positive rate bar
                HStack {
                    Text("Positive")
                        .font(.avenirCaption2)
                        .frame(width: 60, alignment: .leading)
                    
                    ProgressView(value: stats.positiveRate, total: 100)
                        .tint(.green)
                    
                    Text(String(format: "%.0f%%", stats.positiveRate))
                        .font(.avenirCaption2)
                        .frame(width: 40, alignment: .trailing)
                }
            }
            
            // Contact buttons
            HStack(spacing: 16) {
                if let phone = recipient.phone, !phone.isEmpty {
                    Button {
                        if let url = URL(string: "tel://\(phone)") {
                            #if os(iOS)
                            UIApplication.shared.open(url)
                            #else
                            NSWorkspace.shared.open(url)
                            #endif
                        }
                    } label: {
                        Image(systemName: "phone.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.green)
                    }
                }
                
                if let email = recipient.email, !email.isEmpty {
                    Button {
                        if let url = URL(string: "mailto:\(email)") {
                            #if os(iOS)
                            UIApplication.shared.open(url)
                            #else
                            NSWorkspace.shared.open(url)
                            #endif
                        }
                    } label: {
                        Image(systemName: "envelope.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.blue)
                    }
                }
                
                Spacer()
                
                Text(recipient.type?.capitalized ?? "Unknown")
                    .font(.avenirCaption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.1))
                    .cornerRadius(4)
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(12)
    }
}

struct RecipientDetailReportView: View {
    let recipient: Recipient
    @Environment(\.dismiss) private var dismiss
    
    private var submissions: [Submission] {
        recipient.submissions ?? []
    }
    
    private var submissionsByScript: [(String, Int)] {
        let grouped = Dictionary(grouping: submissions, by: { $0.script?.title ?? "Unknown" })
        return grouped.map { ($0.key, $0.value.count) }.sorted { $0.1 > $1.1 }
    }
    
    private var submissionsByStatus: [(String, Int, Color)] {
        let grouped = Dictionary(grouping: submissions, by: { $0.statusDisplayName })
        return grouped.map { (status, subs) in
            (status, subs.count, subs.first?.statusColor ?? .gray)
        }.sorted { $0.1 > $1.1 }
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section("Recipient Info") {
                    LabeledContent("Name", value: recipient.name ?? "Unknown")
                    if let company = recipient.company, !company.isEmpty {
                        LabeledContent("Company", value: company)
                    }
                    LabeledContent("Type", value: recipient.type?.capitalized ?? "Unknown")
                    if let email = recipient.email, !email.isEmpty {
                        LabeledContent("Email", value: email)
                    }
                    if let phone = recipient.phone, !phone.isEmpty {
                        LabeledContent("Phone", value: phone)
                    }
                }
                
                Section("Activity Summary") {
                    LabeledContent("Total Submissions", value: "\(submissions.count)")
                    LabeledContent("Unique Scripts", value: "\(Set(submissions.compactMap { $0.script?.id }).count)")
                    
                    let responded = submissions.filter { $0.status?.lowercased() != "submitted" && $0.status?.lowercased() != "the silent no" }.count
                    let responseRate = submissions.count > 0 ? (Double(responded) / Double(submissions.count) * 100) : 0
                    
                    HStack {
                        Text("Response Rate")
                        Spacer()
                        Text(String(format: "%.1f%%", responseRate))
                            .foregroundColor(responseRate > 50 ? .green : .orange)
                    }
                }
                
                Section("Submissions by Script") {
                    ForEach(submissionsByScript, id: \.0) { title, count in
                        HStack {
                            Text(title)
                            Spacer()
                            Text("\(count)")
                                .foregroundColor(.scriptBlue)
                        }
                    }
                }
                
                Section("Submissions by Status") {
                    ForEach(submissionsByStatus, id: \.0) { status, count, color in
                        HStack {
                            Circle()
                                .fill(color)
                                .frame(width: 8, height: 8)
                            Text(status)
                            Spacer()
                            Text("\(count)")
                                .foregroundColor(color)
                        }
                    }
                }
                
                Section("Submission History") {
                    ForEach(submissions.sorted { ($0.submittedDate ?? .distantPast) > ($1.submittedDate ?? .distantPast) }) { submission in
                        VStack(alignment: .leading) {
                            Text(submission.script?.title ?? "Unknown Script")
                                .font(.avenirSubheadline)
                            HStack {
                                Text(submission.statusDisplayName)
                                    .font(.avenirCaption2)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 2)
                                    .background(submission.statusColor.opacity(0.2))
                                    .foregroundStyle(submission.statusColor)
                                    .cornerRadius(2)
                                
                                Spacer()
                                
                                if let date = submission.submittedDate {
                                    Text(date, format: .dateTime.month().day().year())
                                        .font(.avenirCaption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(recipient.name ?? "Recipient Details")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif

        }
    }
}
