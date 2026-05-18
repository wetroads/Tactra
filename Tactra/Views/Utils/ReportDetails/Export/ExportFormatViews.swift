// Tactra/Views/Utils/ReportDetails/Export/ExportFormatViews.swift — 27 Mar 2026 a1
import SwiftUI

struct FormatCard: View {
    let format: ExportReportView.ExportFormat
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: format.icon)
                    .font(.title2)
                
                Text(format.rawValue)
                    .font(.avenirHeadline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? format.color : Color.secondary.opacity(0.1))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
}

struct ReportCheckbox: View {
    let report: ExportReportView.ReportType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .foregroundColor(isSelected ? .dashboardGold : .secondary)
                
                Image(systemName: report.icon)
                    .font(.avenirCaption)
                    .foregroundColor(.secondary)
                
                Text(report.rawValue)
                    .font(.avenirCaption)
                    .lineLimit(1)
                
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(isSelected ? Color.dashboardGold.opacity(0.1) : Color.secondary.opacity(0.05))
            .cornerRadius(4)
        }
        .buttonStyle(.plain)
    }
}

struct ExportSuccessPopup: View {
    let url: URL
    let format: ExportReportView.ExportFormat
    let onShare: () -> Void
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }
            
            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 60, height: 60)
                    
                    Image(systemName: "checkmark")
                        .font(.system(size: 30))
                        .foregroundColor(.white)
                }
                
                Text("Export Ready!")
                    .font(.avenirTitle2)
                    .fontWeight(.bold)
                
                Text("Your \(format.rawValue) file has been created")
                    .font(.avenirBody)
                    .foregroundStyle(.secondary)
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "doc.fill")
                            .foregroundColor(format.color)
                        Text(url.lastPathComponent)
                            .font(.avenirCaption)
                            .lineLimit(1)
                    }
                    
                    HStack {
                        Image(systemName: "folder")
                            .foregroundColor(.secondary)
                        Text("Temporary Files")
                            .font(.avenirCaption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(8)
                
                Text("Tap Share to save or send the file")
                    .font(.avenirCaption)
                    .foregroundStyle(.secondary)
                
                VStack(spacing: 12) {
                    Button(action: onShare) {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                            Text("Share File")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.dashboardGold)
                        .foregroundColor(.black)
                        .cornerRadius(10)
                    }
                    
                    Button(action: onDismiss) {
                        Text("Done")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.secondary.opacity(0.1))
                            .foregroundColor(.primary)
                            .cornerRadius(10)
                    }
                }
            }
            .padding(24)
            #if os(iOS)
            .background(Color(.systemBackground))
            #else
            .background(Color(nsColor: .windowBackgroundColor))
            #endif
            .cornerRadius(20)
            .padding(40)
            .shadow(radius: 20)
        }
    }
}
