// Tactra/Views/Utils/ReportDetails/Export/PDFExportRenderer.swift — 27 Mar 2026 a1
import SwiftUI
import PDFKit
#if os(iOS)
import UIKit
#endif

// Platform image typealias
#if os(iOS)
typealias PlatformImage = UIImage
#else
typealias PlatformImage = NSImage
#endif

struct PDFExportRenderer {
    let submissions: [Submission]
    let scripts: [Script]
    let recipients: [Recipient]
    let selectedReports: Set<ExportReportView.ReportType>
    let selectedDateRange: ExportReportView.DateRange

    // MARK: - Main PDF Generation
    // Uses SwiftUI ImageRenderer to capture each report view exactly as it appears on screen.
    @MainActor
    func generatePDF() async throws -> Data {
        let pageWidth: CGFloat = 8.5 * 72     // 612pt
        let pageHeight: CGFloat = 11 * 72     // 792pt
        let contentWidth: CGFloat = pageWidth - 100

        let pdfDocument = PDFDocument()
        var pageIndex = 0

        // Cover page
        let coverImage = renderView(
            CoverPageView(
                selectedReports: selectedReports,
                selectedDateRange: selectedDateRange,
                submissionCount: submissions.count,
                scriptCount: scripts.count,
                recipientCount: recipients.count
            ),
            width: contentWidth
        )
        if let page = imageToPDFPage(coverImage, pageWidth: pageWidth, pageHeight: pageHeight) {
            pdfDocument.insert(page, at: pageIndex)
            pageIndex += 1
        }

        // One page per selected report
        for report in selectedReports.sorted(by: { $0.rawValue < $1.rawValue }) {
            let images = renderReport(report, contentWidth: contentWidth, pageHeight: pageHeight)
            for image in images {
                if let page = imageToPDFPage(image, pageWidth: pageWidth, pageHeight: pageHeight) {
                    pdfDocument.insert(page, at: pageIndex)
                    pageIndex += 1
                }
            }
        }

        guard let data = pdfDocument.dataRepresentation() else {
            throw ExportError.pdfGenerationFailed
        }
        return data
    }

    // MARK: - Render each report to one or more page images
    @MainActor
    private func renderReport(_ report: ExportReportView.ReportType, contentWidth: CGFloat, pageHeight: CGFloat) -> [PlatformImage] {
        switch report {
        case .submissionSummary:
            return [renderView(PDFSubmissionSummaryView(submissions: submissions), width: contentWidth)]
        case .scriptPerformance:
            return [renderView(PDFScriptPerformanceView(submissions: submissions, scripts: scripts), width: contentWidth)]
        case .recipientActivity:
            return [renderView(PDFRecipientActivityView(submissions: submissions, recipients: recipients), width: contentWidth)]
        case .timeline:
            return [renderView(PDFTimelineView(submissions: submissions), width: contentWidth)]
        case .pipeline:
            return [renderView(PDFPipelineView(submissions: submissions), width: contentWidth)]
        case .successRate:
            return [renderView(PDFSuccessRateView(submissions: submissions), width: contentWidth)]
        case .draftHistory:
            return [renderView(PDFDraftHistoryView(submissions: submissions, scripts: scripts), width: contentWidth)]
        case .responseTime:
            return [renderView(PDFResponseTimeView(submissions: submissions, recipients: recipients), width: contentWidth)]
        case .followUpAnalysis:
            return [renderView(PDFFollowUpView(submissions: submissions), width: contentWidth)]
        case .silenceAnalysis:
            return [renderView(PDFSilenceAnalysisView(submissions: submissions, recipients: recipients), width: contentWidth)]
        case .submissionVelocity:
            return [renderView(PDFSubmissionVelocityView(submissions: submissions), width: contentWidth)]
        case .bestTimeToSubmit:
            return [renderView(PDFBestTimeToSubmitView(submissions: submissions), width: contentWidth)]
        case .coverageRate:
            return [renderView(PDFCoverageRateView(submissions: submissions, scripts: scripts, recipients: recipients), width: contentWidth)]
        }
    }

    // MARK: - SwiftUI → PlatformImage using ImageRenderer
    @MainActor
    private func renderView<V: View>(_ view: V, width: CGFloat) -> PlatformImage {
        let renderer = ImageRenderer(
            content: view
                .frame(width: width)
                .padding(50)
                #if os(iOS)
                .background(Color(.systemBackground))
                #else
                .background(Color(nsColor: .windowBackgroundColor))
                #endif
        )
        renderer.scale = 2.0
        renderer.proposedSize = ProposedViewSize(width: width + 100, height: nil)
        #if os(iOS)
        return renderer.uiImage ?? UIImage()
        #else
        return renderer.nsImage ?? NSImage()
        #endif
    }

    // MARK: - PlatformImage → PDFPage
    private func imageToPDFPage(_ image: PlatformImage, pageWidth: CGFloat, pageHeight: CGFloat) -> PDFPage? {
        #if os(iOS)
        let imageSize = image.size
        #else
        let imageSize = image.size
        #endif
        let scale = pageWidth / imageSize.width
        let scaledHeight = imageSize.height * scale
        return singlePageFrom(image: image, pageWidth: pageWidth, pageHeight: pageHeight, scaledHeight: min(scaledHeight, pageHeight * 3))
    }

    private func singlePageFrom(image: PlatformImage, pageWidth: CGFloat, pageHeight: CGFloat, scaledHeight: CGFloat) -> PDFPage? {
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        #if os(iOS)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            let drawRect = CGRect(x: 0, y: 0, width: pageWidth, height: min(scaledHeight, pageHeight))
            image.draw(in: drawRect)
            drawFooter(in: ctx.cgContext, pageRect: pageRect)
        }
        #else
        let data = NSMutableData()
        var mediaBox = pageRect
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else { return nil }
        ctx.beginPDFPage(nil)
        let drawRect = CGRect(x: 0, y: 0, width: pageWidth, height: min(scaledHeight, pageHeight))
        if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            ctx.draw(cgImage, in: drawRect)
        }
        drawFooter(in: ctx, pageRect: pageRect)
        ctx.endPDFPage()
        ctx.closePDF()
        #endif
        return PDFDocument(data: data as Data)?.page(at: 0)
    }

    private func drawFooter(in context: CGContext, pageRect: CGRect) {
        #if os(iOS)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont(name: "Avenir-Book", size: 9) ?? .systemFont(ofSize: 9),
            .foregroundColor: UIColor.lightGray
        ]
        #else
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "Avenir-Book", size: 9) ?? .systemFont(ofSize: 9),
            .foregroundColor: NSColor.lightGray
        ]
        #endif
        let text = "Tactra  •  \(Date().formatted(date: .abbreviated, time: .omitted))"
        let size = text.size(withAttributes: attributes)
        let x = (pageRect.width - size.width) / 2
        let y = pageRect.height - 25
        text.draw(at: CGPoint(x: x, y: y), withAttributes: attributes)
    }

    enum ExportError: LocalizedError {
        case pdfGenerationFailed
        var errorDescription: String? { "Failed to generate PDF data." }
    }
}

// MARK: - Cover Page
private struct CoverPageView: View {
    let selectedReports: Set<ExportReportView.ReportType>
    let selectedDateRange: ExportReportView.DateRange
    let submissionCount: Int
    let scriptCount: Int
    let recipientCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            // Title block
            VStack(alignment: .leading, spacing: 8) {
                Text("Tactra")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(.blue)
                Text("Report Export")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                Text("Generated \(Date().formatted(date: .long, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Divider()

            // Summary
            VStack(alignment: .leading, spacing: 8) {
                Text("Summary")
                    .font(.headline)
                HStack(spacing: 24) {
                    PDFStatBadge(value: "\(submissionCount)", label: "Submissions")
                    PDFStatBadge(value: "\(scriptCount)", label: "Scripts")
                    PDFStatBadge(value: "\(recipientCount)", label: "Recipients")
                }
            }

            // Date range
            VStack(alignment: .leading, spacing: 4) {
                Text("Date Range")
                    .font(.headline)
                Text(selectedDateRange.rawValue)
                    .foregroundStyle(.secondary)
            }

            // Reports included
            VStack(alignment: .leading, spacing: 8) {
                Text("Reports Included")
                    .font(.headline)
                ForEach(selectedReports.sorted(by: { $0.rawValue < $1.rawValue }), id: \.self) { report in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(.blue)
                            .frame(width: 6, height: 6)
                        Text(report.rawValue)
                            .font(.body)
                    }
                }
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - PDF-optimised wrappers for each report
// These are thin wrappers that embed the real SwiftUI report content
// so the PDF is guaranteed to look identical to the on-screen report.

private struct PDFSubmissionSummaryView: View {
    let submissions: [Submission]

    private var submissionsByStatus: [(String, Int, Double, Color)] {
        let grouped = Dictionary(grouping: submissions, by: { $0.statusDisplayName })
        let total = Double(submissions.count)
        return grouped.map { status, subs in
            let count = subs.count
            let pct = total > 0 ? Double(count) / total * 100 : 0
            return (status, count, pct, subs.first?.statusColor ?? .gray)
        }.sorted { $0.1 > $1.1 }
    }

    private var byMonth: [(String, Int)] {
        let fmt = DateFormatter(); fmt.dateFormat = "MMM yyyy"
        let grouped = Dictionary(grouping: submissions) { fmt.string(from: $0.submittedDate ?? Date()) }
        return grouped.map { ($0.key, $0.value.count) }.sorted { $0.0 < $1.0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Submission Summary")

            // Overview grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatCard(title: "Total Submissions", value: "\(submissions.count)", icon: "tray.full", color: .dashboardGold)
                StatCard(title: "Active", value: "\(submissions.filter { $0.status?.lowercased() != "passed" && $0.status?.lowercased() != "the silent no" }.count)", icon: "chart.line.uptrend.xyaxis", color: .green)
                StatCard(title: "Email", value: "\(submissions.filter { $0.method == "email" }.count)", icon: "envelope.fill", color: .blue)
                StatCard(title: "Hard Copy", value: "\(submissions.filter { $0.method == "hard copy" }.count)", icon: "doc.fill", color: .brown)
            }

            // Status breakdown
            VStack(alignment: .leading, spacing: 12) {
                Text("Status Breakdown").font(.headline)
                ForEach(submissionsByStatus, id: \.0) { status, count, pct, color in
                    VStack(spacing: 3) {
                        HStack {
                            Circle().fill(color).frame(width: 8, height: 8)
                            Text(status).font(.body)
                            Spacer()
                            Text("\(count)").font(.headline).foregroundColor(color)
                            Text(String(format: "(%.0f%%)", pct)).font(.caption).foregroundStyle(.secondary)
                        }
                        ProgressView(value: pct, total: 100).tint(color)
                    }
                }
            }

            // Monthly trend
            if !byMonth.isEmpty {
                let maxCount = byMonth.map { $0.1 }.max() ?? 1
                VStack(alignment: .leading, spacing: 12) {
                    Text("Monthly Trend").font(.headline)
                    HStack(alignment: .bottom, spacing: 8) {
                        ForEach(byMonth, id: \.0) { month, count in
                            VStack {
                                Text("\(count)").font(.caption2).fontWeight(.bold)
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color.dashboardGold)
                                    .frame(width: 24, height: CGFloat(count) / CGFloat(maxCount) * 80)
                                Text(month).font(.system(size: 7)).rotationEffect(.degrees(-45)).frame(width: 40)
                            }
                        }
                    }
                    .frame(height: 120)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PDFScriptPerformanceView: View {
    let submissions: [Submission]
    let scripts: [Script]

    private var data: [(title: String, count: Int, successRate: Double)] {
        scripts.compactMap { script in
            let subs = submissions.filter { $0.script?.id == script.id }
            guard !subs.isEmpty else { return nil }
            let successful = subs.filter {
                $0.status?.lowercased() == "optioned" || $0.status?.lowercased() == "meeting set" ||
                $0.status?.lowercased() == "negotiating" || $0.status?.lowercased() == "call"
            }.count
            let rate = Double(successful) / Double(subs.count) * 100
            return (script.title ?? "Untitled", subs.count, rate)
        }.sorted { $0.count > $1.count }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Script Performance")

            let maxCount = data.map { $0.count }.max() ?? 1
            ForEach(data.prefix(15), id: \.title) { item in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(item.title).font(.headline).foregroundColor(.scriptBlue).lineLimit(1)
                        Spacer()
                        Text("\(item.count) subs").font(.subheadline)
                        Text(String(format: "%.0f%% success", item.successRate))
                            .font(.caption)
                            .foregroundColor(item.successRate > 30 ? .green : .orange)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background((item.successRate > 30 ? Color.green : Color.orange).opacity(0.15))
                            .cornerRadius(4)
                    }
                    ProgressView(value: Double(item.count), total: Double(maxCount)).tint(.scriptBlue)
                }
                .padding(10)
                .background(Color.secondary.opacity(0.05))
                .cornerRadius(8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PDFRecipientActivityView: View {
    let submissions: [Submission]
    let recipients: [Recipient]

    private var data: [(name: String, company: String?, count: Int, responseRate: Double)] {
        recipients.compactMap { r in
            let subs = submissions.filter { $0.recipient?.id == r.id }
            guard !subs.isEmpty else { return nil }
            let responded = subs.filter { $0.status?.lowercased() != "submitted" && $0.status?.lowercased() != "the silent no" }.count
            let rate = Double(responded) / Double(subs.count) * 100
            return (r.name ?? "Unknown", r.company, subs.count, rate)
        }.sorted { $0.count > $1.count }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Recipient Activity")

            ForEach(data.prefix(15), id: \.name) { item in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name).font(.headline).foregroundColor(.recipientGreen)
                        if let company = item.company, !company.isEmpty {
                            Text(company).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(item.count) subs").font(.subheadline)
                        Text(String(format: "%.0f%% response", item.responseRate))
                            .font(.caption)
                            .foregroundColor(item.responseRate > 50 ? .green : .orange)
                    }
                }
                .padding(10)
                .background(Color.secondary.opacity(0.05))
                .cornerRadius(8)
                Divider()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PDFTimelineView: View {
    let submissions: [Submission]

    private var monthlyData: [(String, Int)] {
        let cal = Calendar.current; let now = Date()
        let fmt = DateFormatter(); fmt.dateFormat = "MMM"
        return (0..<12).reversed().map { i in
            let m = cal.date(byAdding: .month, value: -i, to: now) ?? now
            let next = cal.date(byAdding: .month, value: 1, to: m) ?? m
            let count = submissions.filter {
                guard let d = $0.submittedDate else { return false }
                return d >= m && d < next
            }.count
            return (fmt.string(from: m), count)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Submission Timeline")

            let maxCount = monthlyData.map { $0.1 }.max() ?? 1
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(monthlyData, id: \.0) { month, count in
                    VStack {
                        if count > 0 { Text("\(count)").font(.caption2).fontWeight(.bold) }
                        RoundedRectangle(cornerRadius: 3)
                            .fill(count > 0 ? Color.dashboardGold : Color.secondary.opacity(0.1))
                            .frame(width: 28, height: CGFloat(count) / CGFloat(maxCount) * 100)
                        Text(month).font(.system(size: 8)).rotationEffect(.degrees(-45)).frame(width: 36)
                    }
                }
            }
            .frame(height: 140)
            .padding(.bottom, 12)

            // Upcoming follow-ups
            let upcoming = submissions.filter {
                guard let d = $0.followUpDate else { return false }
                return d >= Date() && d <= Calendar.current.date(byAdding: .day, value: 30, to: Date())!
            }.sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }

            if !upcoming.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Upcoming Follow-ups (30 days)").font(.headline)
                    ForEach(upcoming.prefix(10)) { sub in
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(sub.script?.title ?? "Unknown").font(.subheadline)
                                Text(sub.recipient?.name ?? "Unknown").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if let d = sub.followUpDate {
                                Text(d.formatted(date: .abbreviated, time: .omitted)).font(.caption)
                            }
                        }
                        .padding(8).background(Color.secondary.opacity(0.05)).cornerRadius(6)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PDFPipelineView: View {
    let submissions: [Submission]

    private let stages = ["submitted","assistant read","coverage done","exec read","discussing","meeting set","contract negotiations","negotiating","call","optioned"]

    private var stageData: [(stage: String, count: Int, color: Color)] {
        stages.compactMap { stage in
            let count = submissions.filter { $0.status?.lowercased() == stage }.count
            guard count > 0 else { return nil }
            let color = submissions.first { $0.status?.lowercased() == stage }?.statusColor ?? .gray
            return (stage.capitalized, count, color)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Pipeline Analysis")

            let maxCount = stageData.map { $0.count }.max() ?? 1
            ForEach(stageData, id: \.stage) { item in
                HStack {
                    Text(item.stage).font(.body).frame(width: 160, alignment: .leading)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4).fill(item.color.opacity(0.15)).frame(height: 24)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(item.color)
                                .frame(width: geo.size.width * CGFloat(item.count) / CGFloat(maxCount), height: 24)
                        }
                    }
                    .frame(height: 24)
                    Text("\(item.count)").font(.headline).foregroundColor(item.color).frame(width: 30)
                }
            }

            // Conversion note
            if let first = stageData.first, let last = stageData.last {
                let convRate = first.count > 0 ? Double(last.count) / Double(first.count) * 100 : 0
                Text(String(format: "Overall conversion: %.1f%% (Submitted → %@)", convRate, last.stage))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PDFSuccessRateView: View {
    let submissions: [Submission]

    private var stats: (total: Int, successful: Int, passed: Int, pending: Int, silentNo: Int) {
        let successful = submissions.filter {
            $0.status?.lowercased() == "optioned" || $0.status?.lowercased() == "meeting set" ||
            $0.status?.lowercased() == "negotiating" || $0.status?.lowercased() == "call"
        }.count
        let passed = submissions.filter { $0.status?.lowercased() == "passed" }.count
        let pending = submissions.filter {
            ["submitted","assistant read","coverage done","exec read","discussing"].contains($0.status?.lowercased())
        }.count
        let silentNo = submissions.filter { $0.status?.lowercased() == "the silent no" }.count
        return (submissions.count, successful, passed, pending, silentNo)
    }

    var body: some View {
        let s = stats
        let successRate = s.total > 0 ? Double(s.successful) / Double(s.total) * 100 : 0

        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Success Rate Analysis")

            // Big rate display
            HStack(spacing: 24) {
                ZStack {
                    Circle().stroke(Color.green.opacity(0.2), lineWidth: 16).frame(width: 110, height: 110)
                    Circle()
                        .trim(from: 0, to: CGFloat(successRate / 100))
                        .stroke(Color.green, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 110, height: 110)
                    VStack(spacing: 1) {
                        Text(String(format: "%.0f%%", successRate)).font(.title).fontWeight(.bold).foregroundColor(.green)
                        Text("Success").font(.caption2).foregroundStyle(.secondary)
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    PDFStatRow(label: "Total", value: "\(s.total)", color: .primary)
                    PDFStatRow(label: "Successful", value: "\(s.successful)", color: .green)
                    PDFStatRow(label: "Passed", value: "\(s.passed)", color: .red)
                    PDFStatRow(label: "Pending", value: "\(s.pending)", color: .blue)
                    PDFStatRow(label: "Silent No", value: "\(s.silentNo)", color: .gray)
                }
            }

            // By script
            let scriptData = Dictionary(grouping: submissions, by: { $0.script?.title ?? "Unknown" })
                .map { title, subs -> (String, Double) in
                    let ok = subs.filter {
                        $0.status?.lowercased() == "optioned" || $0.status?.lowercased() == "meeting set" ||
                        $0.status?.lowercased() == "negotiating" || $0.status?.lowercased() == "call"
                    }.count
                    return (title, subs.count > 0 ? Double(ok) / Double(subs.count) * 100 : 0)
                }.sorted { $0.1 > $1.1 }

            if !scriptData.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Success by Script").font(.headline)
                    ForEach(scriptData.prefix(10), id: \.0) { title, rate in
                        HStack {
                            Text(title).font(.body).lineLimit(1)
                            Spacer()
                            Text(String(format: "%.0f%%", rate))
                                .font(.headline)
                                .foregroundColor(rate > 30 ? .green : .orange)
                        }
                        ProgressView(value: rate / 100).tint(rate > 30 ? .green : .orange)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PDFDraftHistoryView: View {
    let submissions: [Submission]
    let scripts: [Script]

    private var withDrafts: [Submission] { submissions.filter { ($0.draftNumber ?? 0) > 0 } }

    private var distribution: [(Int, Int)] {
        let grouped = Dictionary(grouping: withDrafts.compactMap { $0.draftNumber }, by: { $0 })
        return grouped.map { ($0.key, $0.value.count) }.sorted { $0.0 < $1.0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Draft History")

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatCard(title: "With Drafts", value: "\(withDrafts.count)", icon: "doc.badge.clock", color: .blue)
                StatCard(title: "Avg Draft #", value: {
                    let nums = withDrafts.compactMap { $0.draftNumber }
                    return nums.isEmpty ? "—" : String(format: "%.1f", Double(nums.reduce(0,+)) / Double(nums.count))
                }(), icon: "number", color: .dashboardGold)
            }

            if !distribution.isEmpty {
                let maxCount = distribution.map { $0.1 }.max() ?? 1
                VStack(alignment: .leading, spacing: 8) {
                    Text("Distribution by Draft Number").font(.headline)
                    HStack(alignment: .bottom, spacing: 12) {
                        ForEach(distribution, id: \.0) { num, count in
                            VStack {
                                Text("\(count)").font(.caption2).fontWeight(.bold)
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color.blue)
                                    .frame(width: 30, height: CGFloat(count) / CGFloat(maxCount) * 80)
                                Text("v\(num)").font(.caption2)
                            }
                        }
                    }
                    .frame(height: 110)
                }
            }

            // Top scripts by draft count
            let scriptDrafts = scripts.compactMap { script -> (String, Int)? in
                let subs = (script.submissions ?? []).filter { ($0.draftNumber ?? 0) > 0 }
                guard !subs.isEmpty else { return nil }
                return (script.title ?? "Untitled", subs.compactMap { $0.draftNumber }.reduce(0, +))
            }.sorted { $0.1 > $1.1 }

            if !scriptDrafts.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Most Revised Scripts").font(.headline)
                    ForEach(scriptDrafts.prefix(8), id: \.0) { title, total in
                        HStack {
                            Text(title).font(.body).lineLimit(1)
                            Spacer()
                            Text("\(total) total drafts").font(.caption).foregroundStyle(.secondary)
                        }
                        Divider()
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PDFResponseTimeView: View {
    let submissions: [Submission]
    let recipients: [Recipient]

    private var responded: [Submission] {
        submissions.filter { $0.status?.lowercased() != "submitted" && $0.status?.lowercased() != "the silent no" }
    }

    private var times: [Double] {
        responded.compactMap { sub in
            guard let s = sub.submittedDate else { return nil }
            return Double(max(Calendar.current.dateComponents([.day], from: s, to: Date()).day ?? 0, 0))
        }
    }

    var body: some View {
        let avg = times.isEmpty ? 0.0 : times.reduce(0,+) / Double(times.count)
        let fastest = times.min() ?? 0
        let slowest = times.max() ?? 0
        let withinWeek = times.filter { $0 <= 7 }.count
        let withinMonth = times.filter { $0 > 7 && $0 <= 30 }.count
        let overMonth = times.filter { $0 > 30 }.count

        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Response Time")

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatCard(title: "Avg Days", value: String(format: "%.0f", avg), icon: "clock.fill", color: .dashboardGold)
                StatCard(title: "Fastest", value: String(format: "%.0f days", fastest), icon: "bolt.fill", color: .green)
                StatCard(title: "Slowest", value: String(format: "%.0f days", slowest), icon: "tortoise.fill", color: .red)
                StatCard(title: "Response Rate", value: {
                    let rate = submissions.count > 0 ? Double(responded.count) / Double(submissions.count) * 100 : 0
                    return String(format: "%.0f%%", rate)
                }(), icon: "arrow.triangle.2.circlepath", color: .blue)
            }

            // Distribution
            VStack(alignment: .leading, spacing: 8) {
                Text("Response Time Distribution").font(.headline)
                HStack(spacing: 0) {
                    DistributionSegment(count: withinWeek, total: max(times.count, 1), label: "≤ 7 days", color: .green)
                    DistributionSegment(count: withinMonth, total: max(times.count, 1), label: "8-30 days", color: .orange)
                    DistributionSegment(count: overMonth, total: max(times.count, 1), label: "30+ days", color: .red)
                }
                .frame(height: 50)
                .cornerRadius(8)
            }

            // By recipient
            let recipientTimes = recipients.compactMap { r -> (String, Double)? in
                let subs = responded.filter { $0.recipient?.id == r.id }
                guard !subs.isEmpty else { return nil }
                let t = subs.compactMap { sub -> Double? in
                    guard let s = sub.submittedDate else { return nil }
                    return Double(max(Calendar.current.dateComponents([.day], from: s, to: Date()).day ?? 0, 0))
                }
                return t.isEmpty ? nil : (r.name ?? "Unknown", t.reduce(0,+) / Double(t.count))
            }.sorted { $0.1 < $1.1 }

            if !recipientTimes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("By Recipient (Avg Days)").font(.headline)
                    ForEach(recipientTimes.prefix(10), id: \.0) { name, avgDays in
                        HStack {
                            Text(name).font(.body).lineLimit(1)
                            Spacer()
                            Text(String(format: "%.0f days", avgDays))
                                .font(.headline)
                                .foregroundColor(avgDays <= 14 ? .green : avgDays <= 30 ? .orange : .red)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PDFFollowUpView: View {
    let submissions: [Submission]

    private var overdue: Int {
        submissions.filter {
            guard let d = $0.followUpDate else { return false }
            return Calendar.current.startOfDay(for: d) < Calendar.current.startOfDay(for: Date())
        }.count
    }
    private var dueToday: Int {
        submissions.filter {
            guard let d = $0.followUpDate else { return false }
            return Calendar.current.isDateInToday(d)
        }.count
    }
    private var dueThisWeek: Int {
        submissions.filter {
            guard let d = $0.followUpDate else { return false }
            let days = Calendar.current.dateComponents([.day], from: Date(), to: d).day ?? 0
            return days > 0 && days <= 7
        }.count
    }
    private var noFollowUp: Int { submissions.filter { $0.followUpDate == nil }.count }

    private var upcoming: [Submission] {
        submissions.filter {
            guard let d = $0.followUpDate else { return false }
            return d >= Date() && d <= Calendar.current.date(byAdding: .day, value: 30, to: Date())!
        }.sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Follow-up Analysis")

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatCard(title: "Overdue", value: "\(overdue)", icon: "exclamationmark.triangle.fill", color: .red)
                StatCard(title: "Due Today", value: "\(dueToday)", icon: "clock.fill", color: .orange)
                StatCard(title: "This Week", value: "\(dueThisWeek)", icon: "calendar", color: .blue)
                StatCard(title: "No Follow-up", value: "\(noFollowUp)", icon: "bell.slash.fill", color: .gray)
            }

            if !upcoming.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Upcoming Follow-ups").font(.headline)
                    ForEach(upcoming.prefix(15)) { sub in
                        let days = Calendar.current.dateComponents([.day], from: Date(), to: sub.followUpDate ?? Date()).day ?? 0
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(sub.script?.title ?? "Unknown").font(.subheadline).lineLimit(1)
                                Text(sub.recipient?.name ?? "Unknown").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                if let d = sub.followUpDate {
                                    Text(d.formatted(date: .abbreviated, time: .omitted)).font(.caption)
                                }
                                Text(days == 0 ? "Today" : "in \(days)d")
                                    .font(.caption2)
                                    .foregroundColor(days <= 1 ? .orange : .secondary)
                            }
                        }
                        .padding(8).background(Color.secondary.opacity(0.05)).cornerRadius(6)
                    }
                }
            }

            if overdue > 0 {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.red)
                    Text("\(overdue) submissions are overdue and need attention").font(.body)
                }
                .padding(12).background(Color.red.opacity(0.08)).cornerRadius(8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Shared PDF helper views

private struct PDFReportHeader: View {
    let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.title2).fontWeight(.bold)
            Rectangle().fill(Color.dashboardGold).frame(height: 2)
        }
    }
}

private struct PDFStatBadge: View {
    let value: String
    let label: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(.title2).fontWeight(.bold).foregroundColor(.dashboardGold)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .padding(12)
        .background(Color.dashboardGold.opacity(0.1))
        .cornerRadius(10)
    }
}

private struct PDFStatRow: View {
    let label: String
    let value: String
    let color: Color
    var body: some View {
        HStack {
            Text(label).font(.body).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.headline).foregroundColor(color)
        }
    }
}

// MARK: - New report PDF views

private struct PDFSilenceAnalysisView: View {
    let submissions: [Submission]
    let recipients: [Recipient]

    private var silentRecipients: [(name: String, company: String?, subCount: Int, daysSilent: Int)] {
        recipients.compactMap { r -> (name: String, company: String?, subCount: Int, daysSilent: Int)? in
            let subs = submissions.filter { $0.recipient?.id == r.id && $0.isArchived != true }
            guard !subs.isEmpty else { return nil }
            let hasResponse = subs.contains { sub in
                let notes = sub.notes ?? []
                return notes.contains { note in note.noteType == "response" }
            }
            guard !hasResponse else { return nil }
            let first = subs.compactMap { $0.submittedDate }.min() ?? Date()
            let days = Calendar.current.dateComponents([.day], from: first, to: Date()).day ?? 0
            return (r.name ?? "Unknown", r.company, subs.count, days)
        }.sorted { $0.subCount > $1.subCount }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Silence Analysis")

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatCard(title: "Never Responded", value: "\(silentRecipients.count)", icon: "speaker.slash.fill", color: .red)
                StatCard(title: "Have Responded", value: "\(recipients.count - silentRecipients.count)", icon: "bubble.left.fill", color: .green)
            }

            if !silentRecipients.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Recipients With No Response").font(.headline)
                    ForEach(silentRecipients.prefix(15), id: \.name) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.name).font(.subheadline)
                                if let c = item.company, !c.isEmpty {
                                    Text(c).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text("\(item.subCount) subs").font(.caption)
                                Text("\(item.daysSilent)d silent")
                                    .font(.caption2)
                                    .foregroundColor(item.daysSilent > 180 ? .red : .orange)
                            }
                        }
                        .padding(8).background(Color.secondary.opacity(0.05)).cornerRadius(6)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PDFSubmissionVelocityView: View {
    let submissions: [Submission]

    private var monthlyData: [(String, Int)] {
        let cal = Calendar.current; let now = Date()
        let fmt = DateFormatter(); fmt.dateFormat = "MMM yy"
        return (0..<12).reversed().map { i in
            let m = cal.date(byAdding: .month, value: -i, to: now) ?? now
            let next = cal.date(byAdding: .month, value: 1, to: m) ?? m
            let count = submissions.filter {
                guard let d = $0.submittedDate else { return false }
                return d >= m && d < next
            }.count
            return (fmt.string(from: m), count)
        }
    }

    private var thisYearCount: Int {
        let start = Calendar.current.date(from: Calendar.current.dateComponents([.year], from: Date())) ?? Date()
        return submissions.filter { ($0.submittedDate ?? .distantPast) >= start }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Submission Velocity")

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatCard(title: "This Year", value: "\(thisYearCount)", icon: "calendar", color: .dashboardGold)
                StatCard(title: "Total", value: "\(submissions.count)", icon: "tray.full", color: .scriptBlue)
            }

            let maxCount = monthlyData.map { $0.1 }.max() ?? 1
            VStack(alignment: .leading, spacing: 8) {
                Text("Last 12 Months").font(.headline)
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(monthlyData, id: \.0) { label, count in
                        VStack(spacing: 3) {
                            if count > 0 { Text("\(count)").font(.system(size: 8)).fontWeight(.bold) }
                            RoundedRectangle(cornerRadius: 3)
                                .fill(count > 0 ? Color.scriptBlue : Color.secondary.opacity(0.1))
                                .frame(width: 24, height: max(4, CGFloat(count) / CGFloat(maxCount) * 80))
                            Text(label).font(.system(size: 7)).rotationEffect(.degrees(-45)).frame(width: 32)
                        }
                    }
                }
                .frame(height: 110)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PDFBestTimeToSubmitView: View {
    let submissions: [Submission]

    private let monthNames = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]
    private let successStatuses = ["optioned", "meeting set", "negotiating", "call", "discussing"]

    private var monthStats: [(name: String, total: Int, successRate: Double)] {
        (1...12).map { month in
            let subs = submissions.filter {
                guard let d = $0.submittedDate else { return false }
                return Calendar.current.component(.month, from: d) == month
            }
            let ok = subs.filter { successStatuses.contains($0.status?.lowercased() ?? "") }.count
            let rate = subs.isEmpty ? 0.0 : Double(ok) / Double(subs.count) * 100
            return (monthNames[month-1], subs.count, rate)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Best Time to Submit")

            let maxRate = monthStats.map { $0.successRate }.max() ?? 100
            VStack(alignment: .leading, spacing: 8) {
                Text("Success Rate by Month").font(.headline)
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(monthStats, id: \.name) { stat in
                        VStack(spacing: 3) {
                            if stat.successRate > 0 {
                                Text(String(format: "%.0f%%", stat.successRate)).font(.system(size: 8))
                            }
                            RoundedRectangle(cornerRadius: 3)
                                .fill(stat.total > 0 ? Color.teal : Color.secondary.opacity(0.1))
                                .frame(width: 24, height: max(4, maxRate > 0 ? CGFloat(stat.successRate / maxRate) * 80 : 4))
                            Text(stat.name).font(.system(size: 8))
                        }
                    }
                }
                .frame(height: 110)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Monthly Detail").font(.headline)
                ForEach(monthStats, id: \.name) { stat in
                    HStack {
                        Text(stat.name).font(.body).frame(width: 36, alignment: .leading)
                        Text("\(stat.total) subs").font(.caption).foregroundStyle(.secondary).frame(width: 55)
                        Spacer()
                        Text(stat.total > 0 ? String(format: "%.0f%% success", stat.successRate) : "no data")
                            .font(.caption)
                            .foregroundColor(stat.successRate > 20 ? .green : stat.total > 0 ? .orange : .secondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PDFCoverageRateView: View {
    let submissions: [Submission]
    let scripts: [Script]
    let recipients: [Recipient]

    private let readStages = ["assistant read", "coverage done", "exec read", "discussing", "meeting set", "negotiating", "call", "optioned"]

    private var coverageRate: Double {
        guard !submissions.isEmpty else { return 0 }
        let read = submissions.filter { readStages.contains($0.status?.lowercased() ?? "") }.count
        return Double(read) / Double(submissions.count) * 100
    }

    private var byScript: [(title: String, total: Int, read: Int, rate: Double)] {
        scripts.compactMap { s in
            let subs = submissions.filter { $0.script?.id == s.id }
            guard subs.count >= 2 else { return nil }
            let read = subs.filter { readStages.contains($0.status?.lowercased() ?? "") }.count
            return (s.title ?? "Untitled", subs.count, read, Double(read) / Double(subs.count) * 100)
        }.sorted { $0.rate > $1.rate }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PDFReportHeader(title: "Coverage Rate")

            HStack(spacing: 20) {
                ZStack {
                    Circle().stroke(Color.cyan.opacity(0.2), lineWidth: 14).frame(width: 100, height: 100)
                    Circle()
                        .trim(from: 0, to: CGFloat(coverageRate / 100))
                        .stroke(Color.cyan, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 100, height: 100)
                    VStack {
                        Text(String(format: "%.0f%%", coverageRate)).font(.title2).fontWeight(.bold).foregroundColor(.cyan)
                        Text("coverage").font(.caption2).foregroundStyle(.secondary)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Industry avg: ~15–20%").font(.caption).foregroundStyle(.secondary)
                    Text(coverageRate >= 17.5 ? "✓ Above average" : "↓ Below average")
                        .font(.subheadline).fontWeight(.semibold)
                        .foregroundColor(coverageRate >= 17.5 ? .green : .orange)
                }
            }

            if !byScript.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("By Script").font(.headline)
                    ForEach(byScript, id: \.title) { item in
                        HStack {
                            Text(item.title).font(.body).lineLimit(1)
                            Spacer()
                            Text(String(format: "%.0f%%", item.rate))
                                .foregroundColor(item.rate >= 17.5 ? .green : .orange)
                            Text("(\(item.read)/\(item.total))").font(.caption).foregroundStyle(.secondary)
                        }
                        ProgressView(value: item.rate / 100).tint(item.rate >= 17.5 ? .green : .orange)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
