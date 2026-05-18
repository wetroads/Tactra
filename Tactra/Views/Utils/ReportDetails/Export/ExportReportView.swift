// Tactra/Views/Utils/ReportDetails/Export/ExportReportView.swift — 27 Mar 2026 a1
import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ExportReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var submissions: [Submission]
    @Query private var scripts: [Script]
    @Query private var recipients: [Recipient]
    
    @State private var selectedFormat: ExportFormat = .pdf
    @State private var selectedDateRange: DateRange = .allTime
    @State private var selectedReports: Set<ReportType> = [.submissionSummary]
    @State private var isGenerating = false
    #if os(iOS)
    @State private var showingShareSheet = false
    #endif
    @State private var exportURL: URL?
    @State private var exportProgress: Double = 0
    @State private var showingSuccessPopup = false
    @State private var exportErrorMessage = ""
    @State private var showingExportError = false
    
    enum ExportFormat: String, CaseIterable {
        case pdf = "PDF", csv = "CSV", json = "JSON"
        var icon: String {
            switch self {
            case .pdf: return "doc.fill"
            case .csv: return "tablecells.fill"
            case .json: return "curlybraces"
            }
        }
        var fileExtension: String {
            switch self {
            case .pdf: return "pdf"
            case .csv: return "csv"
            case .json: return "json"
            }
        }
        var color: Color {
            switch self {
            case .pdf: return .red
            case .csv: return .green
            case .json: return .blue
            }
        }
    }
    
    enum DateRange: String, CaseIterable {
        case allTime = "All Time", thisYear = "This Year", last90Days = "Last 90 Days", last30Days = "Last 30 Days", custom = "Custom Range"
    }
    
    enum ReportType: String, CaseIterable, Hashable {
        case submissionSummary  = "Submission Summary"
        case scriptPerformance  = "Script Performance"
        case recipientActivity  = "Recipient Activity"
        case timeline           = "Timeline Analysis"
        case pipeline           = "Pipeline Analysis"
        case successRate        = "Success Rate"
        case responseTime       = "Response Time"
        case followUpAnalysis   = "Follow-up Analysis"
        case silenceAnalysis    = "Silence Analysis"
        case submissionVelocity = "Submission Velocity"
        case bestTimeToSubmit   = "Best Time to Submit"
        case coverageRate       = "Coverage Rate"
        case draftHistory       = "Draft History"

        var icon: String {
            switch self {
            case .submissionSummary:  return "tray.full"
            case .scriptPerformance:  return "doc.text.fill"
            case .recipientActivity:  return "person.2.fill"
            case .timeline:           return "calendar"
            case .pipeline:           return "arrow.triangle.branch"
            case .successRate:        return "chart.line.uptrend.xyaxis"
            case .responseTime:       return "clock"
            case .followUpAnalysis:   return "bell.fill"
            case .silenceAnalysis:    return "speaker.slash.fill"
            case .submissionVelocity: return "speedometer"
            case .bestTimeToSubmit:   return "calendar.badge.checkmark"
            case .coverageRate:       return "eye.fill"
            case .draftHistory:       return "doc.badge.clock"
            }
        }
    }
    
    @State private var startDate = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
    @State private var endDate = Date()
    
    private var filteredSubmissions: [Submission] {
        let calendar = Calendar.current
        let now = Date()
        
        switch selectedDateRange {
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
        case .custom:
            return submissions.filter {
                guard let date = $0.submittedDate else { return false }
                return date >= startDate && date <= endDate
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    formatSection
                    dateRangeSection
                    reportSelectionSection
                    exportOptionsSection
                    progressSection
                    exportButtonSection
                }
                .padding(.vertical)
            }
            .navigationTitle("Export Reports")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                }
            }
            .sheet(isPresented: $showingShareSheet) {
                if let url = exportURL {
                    ShareSheet(activityItems: [url])
                }
            }
            #else
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.font(.avenirBody)
                }
            }
            #endif
            .overlay {
                if showingSuccessPopup, let url = exportURL {
                    ExportSuccessPopup(
                        url: url,
                        format: selectedFormat,
                        onShare: {
                            #if os(iOS)
                            showingShareSheet = true
                            #else
                            if let url = exportURL {
                                let panel = NSSavePanel()
                                panel.nameFieldStringValue = url.lastPathComponent
                                panel.begin { response in
                                    if response == .OK, let dest = panel.url {
                                        try? FileManager.default.copyItem(at: url, to: dest)
                                        NSWorkspace.shared.activateFileViewerSelecting([dest])
                                    }
                                }
                            }
                            #endif
                        },
                        onDismiss: {
                            showingSuccessPopup = false
                            exportURL = nil
                        }
                    )
                    .transition(.opacity)
                }
            }
            .alert("Export Failed", isPresented: $showingExportError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(exportErrorMessage)
            }
        }
    }
    
    private var formatSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Export Format").font(.avenirHeadline)
            HStack(spacing: 12) {
                ForEach(ExportFormat.allCases, id: \.self) { format in
                    FormatCard(
                        format: format,
                        isSelected: selectedFormat == format,
                        action: { selectedFormat = format }
                    )
                }
            }
        }
        .padding(.horizontal)
    }
    
    private var dateRangeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Date Range").font(.avenirHeadline)
            Picker("Date Range", selection: $selectedDateRange) {
                ForEach(DateRange.allCases, id: \.self) { range in
                    Text(range.rawValue).tag(range)
                }
            }
            .pickerStyle(.segmented)
            
            if selectedDateRange == .custom {
                VStack(spacing: 12) {
                    DatePicker("Start Date", selection: $startDate, displayedComponents: .date)
                    DatePicker("End Date", selection: $endDate, displayedComponents: .date)
                }
                .padding()
                .background(Color.secondary.opacity(0.05))
                .cornerRadius(8)
            }
        }
        .padding(.horizontal)
    }
    
    private var reportSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Reports to Export").font(.avenirHeadline)
                Spacer()
                Button("Select All") {
                    if selectedReports.count == ReportType.allCases.count {
                        selectedReports.removeAll()
                    } else {
                        selectedReports = Set(ReportType.allCases)
                    }
                }
                .font(.avenirCaption)
                .foregroundColor(.dashboardGold)
            }
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(ReportType.allCases, id: \.self) { report in
                    ReportCheckbox(
                        report: report,
                        isSelected: selectedReports.contains(report),
                        action: {
                            if selectedReports.contains(report) {
                                selectedReports.remove(report)
                            } else {
                                selectedReports.insert(report)
                            }
                        }
                    )
                }
            }
        }
        .padding(.horizontal)
    }
    
    private var exportOptionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Export Options").font(.avenirHeadline)
            Toggle("Include Summary Data", isOn: .constant(true))
            Toggle("Include Charts", isOn: .constant(true))
            Toggle("Include Raw Data", isOn: .constant(false))
            Toggle("Include Timestamps", isOn: .constant(true))
        }
        .padding(.horizontal)
    }
    
    private var progressSection: some View {
        Group {
            if isGenerating {
                VStack(spacing: 12) {
                    let clampedProgress = min(max(exportProgress, 0), 1.0)
                    ProgressView(value: clampedProgress, total: 1.0)
                        .progressViewStyle(.linear)
                        .tint(.dashboardGold)
                    
                    Text("Generating export... \(Int(exportProgress * 100))%")
                        .font(.avenirCaption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)
            }
        }
    }
    
    private var exportButtonSection: some View {
        Button(action: generateExport) {
            HStack {
                Image(systemName: "square.and.arrow.up.fill")
                Text("Export \(selectedReports.count) Report\(selectedReports.count == 1 ? "" : "s")")
                Spacer()
                Text(selectedFormat.rawValue)
                    .font(.avenirCaption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.2))
                    .cornerRadius(4)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(selectedReports.isEmpty || isGenerating ? Color.gray : Color.dashboardGold)
            .foregroundColor(selectedReports.isEmpty || isGenerating ? .white : .black)
            .cornerRadius(12)
        }
        .disabled(selectedReports.isEmpty || isGenerating)
        .padding(.horizontal)
    }
    
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        return formatter.string(from: Date())
    }
    
    private func generateExport() {
        isGenerating = true
        exportProgress = 0
        
        let submissions = Array(filteredSubmissions)
        let scripts = Array(self.scripts)
        let recipients = Array(self.recipients)
        let reports = selectedReports
        let dateRange = selectedDateRange
        let format = selectedFormat
        let fileName = "Tactra_Export_\(formattedDate).\(selectedFormat.fileExtension)"
        let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        Task { @MainActor in
            exportProgress = 0.3
            do {
                switch format {
                case .pdf:
                    let renderer = PDFExportRenderer(
                        submissions: submissions,
                        scripts: scripts,
                        recipients: recipients,
                        selectedReports: reports,
                        selectedDateRange: dateRange
                    )
                    exportProgress = 0.6
                    let data = try await renderer.generatePDF()
                    exportProgress = 0.9
                    try data.write(to: fileURL)
                case .csv:
                    let generator = CSVExportGenerator(
                        submissions: submissions,
                        scripts: scripts,
                        recipients: recipients,
                        selectedReports: reports,
                        selectedDateRange: dateRange
                    )
                    exportProgress = 0.8
                    try generator.generateCSV().write(to: fileURL, atomically: true, encoding: .utf8)
                case .json:
                    let generator = JSONExportGenerator(
                        submissions: submissions,
                        scripts: scripts,
                        recipients: recipients,
                        selectedReports: reports,
                        selectedDateRange: dateRange
                    )
                    exportProgress = 0.8
                    try generator.generateJSON().write(to: fileURL)
                }
                
                exportProgress = 1.0
                exportURL = fileURL
                isGenerating = false
                showingSuccessPopup = true
            } catch {
                exportErrorMessage = error.localizedDescription
                isGenerating = false
                showingExportError = true
            }
        }
    }
}
