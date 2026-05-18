import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct BackupRestoreView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var backupManager = BackupManager()

    @State private var backups: [BackupEntry] = []
    @State private var showingNamePopup = false
    @State private var showingRestoreSheet = false
    @State private var entryToDelete: BackupEntry?
    @State private var entryToRestore: BackupEntry?
    @State private var showingDeleteConfirm = false
    @State private var showingRestoreConfirm = false
    @State private var showingExporter = false
    @State private var exportData: Data?
    @State private var showingImporter = false

    var body: some View {
        List {

            // MARK: - Create backup
            Section(header: Text("Create Backup").font(.avenirBody)) {
                Button {
                    showingNamePopup = true
                } label: {
                    HStack {
                        Image(systemName: "internaldrive")
                            .foregroundColor(.scriptBlue).frame(width: 28)
                        Text("Save Backup to Device")
                            .font(.avenirBody).foregroundColor(.scriptBlue)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)

                Button {
                    exportData = backupManager.exportData(modelContext: modelContext)
                    if exportData != nil { showingExporter = true }
                } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundColor(.dashboardGold).frame(width: 28)
                        Text("Export / Share")
                            .font(.avenirBody).foregroundColor(.dashboardGold)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }

            // MARK: - Restore
            Section(header: Text("Restore").font(.avenirBody)) {
                Button {
                    refreshBackups()
                    showingRestoreSheet = true
                } label: {
                    HStack {
                        Image(systemName: "arrow.counterclockwise.circle")
                            .foregroundColor(.recipientGreen).frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Restore from Saved Backup")
                                .font(.avenirBody).foregroundColor(.recipientGreen)
                            Text("\(backups.count) backup\(backups.count == 1 ? "" : "s") available")
                                .font(.avenirCaption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)

                Button {
                    showingImporter = true
                } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.down")
                            .foregroundColor(.recipientGreen).frame(width: 28)
                        Text("Import External File")
                            .font(.avenirBody).foregroundColor(.recipientGreen)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }

            // MARK: - Saved backups overview
            Section(header: Text("Saved Backups (\(backups.count))").font(.avenirBody)) {
                if backups.isEmpty {
                    Text("No saved backups yet. Use \"Save Backup to Device\" to create one.")
                        .font(.avenirBody).foregroundStyle(.secondary).italic()
                } else {
                    ForEach(backups) { entry in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(entry.name)
                                .font(.avenirHeadline)
                            Text("\(entry.formattedDate)  ·  \(entry.formattedSize)")
                                .font(.avenirCaption).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                entryToDelete = entry
                                showingDeleteConfirm = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text("Backup & Restore")
                        .font(.avenirTitle2)
                        .foregroundColor(.scriptBlue)
                    Rectangle()
                        .fill(LinearGradient(colors: [.clear, .scriptBlue, .clear], startPoint: .leading, endPoint: .trailing))
                        .frame(height: 1)
                        .padding(.horizontal, 8)
                }
            }
        }
        .onAppear {
            refreshBackups()
            print("Backup dir: \(backupManager.availableBackups())")
        }

        // Each sheet on its own modifier to avoid conflicts
        .sheet(isPresented: $showingNamePopup) {
            BackupNameSheet { name in
                backupManager.saveBackup(name: name, modelContext: modelContext)
                refreshBackups()
            }
        }
        .sheet(isPresented: $showingRestoreSheet) {
            RestorePickerSheet(backups: backups) { entry in
                entryToRestore = entry
                showingRestoreConfirm = true
            }
        }
        .alert("Delete Backup?", isPresented: $showingDeleteConfirm) {
            Button("Cancel", role: .cancel) { entryToDelete = nil }
            Button("Delete", role: .destructive) {
                if let e = entryToDelete { backupManager.deleteBackup(e); refreshBackups() }
                entryToDelete = nil
            }
        } message: {
            Text("Are you sure you want to delete \"\(entryToDelete?.name ?? "")\"? This cannot be undone.")
        }
        .alert("Restore \"\(entryToRestore?.name ?? "")\"?", isPresented: $showingRestoreConfirm) {
            Button("Cancel", role: .cancel) { entryToRestore = nil }
            Button("Restore", role: .destructive) {
                if let e = entryToRestore { backupManager.restoreBackup(e, modelContext: modelContext) }
                entryToRestore = nil
            }
        } message: {
            Text("This will replace ALL current data with the selected backup. This cannot be undone.")
        }
        .alert("Error", isPresented: $backupManager.showError) {
            Button("OK", role: .cancel) { }
        } message: { Text(backupManager.errorMessage) }
        .alert("Success", isPresented: $backupManager.showSuccess) {
            Button("OK", role: .cancel) { refreshBackups() }
        } message: { Text(backupManager.successMessage) }
        .fileExporter(
            isPresented: $showingExporter,
            document: BackupDocument(data: exportData ?? Data()),
            contentType: .json,
            defaultFilename: "Tactra_\(autoName()).json"
        ) { result in
            if case .failure(let e) = result {
                backupManager.errorMessage = e.localizedDescription
                backupManager.showError = true
            }
        }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url):
                backupManager.importData(from: url, modelContext: modelContext)
                refreshBackups()
            case .failure(let e):
                backupManager.errorMessage = e.localizedDescription
                backupManager.showError = true
            }
        }
    }

    private func refreshBackups() {
        backups = backupManager.availableBackups()
    }

    private func autoName() -> String {
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd_HHmm"
        return "Backup_\(f.string(from: Date()))"
    }
}

// MARK: - Name popup sheet
struct BackupNameSheet: View {
    let onSave: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @FocusState private var focused: Bool

    private var placeholder: String {
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd_HHmm"
        return "Backup_\(f.string(from: Date()))"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "internaldrive")
                        .font(.system(size: 52))
                        .foregroundColor(.scriptBlue)
                    Text("Name Your Backup")
                        .font(.avenirTitle2).fontWeight(.bold)
                    Text("Give this backup a meaningful name so you can identify it later.")
                        .font(.avenirBody).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Backup Name")
                        .font(.avenirHeadline).foregroundStyle(.secondary)
                        .padding(.horizontal, 24)
                    TextField(placeholder, text: $name)
                        .font(.avenirBody)
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
                        .focused($focused)
                        .padding(.horizontal, 24)
                    Text("Leave blank to use the auto-generated timestamp name.")
                        .font(.avenirCaption).foregroundStyle(.secondary)
                        .padding(.horizontal, 24)
                }
                Button {
                    onSave(name.trimmingCharacters(in: .whitespacesAndNewlines))
                    dismiss()
                } label: {
                    Text("Save Backup")
                        .font(.avenirHeadline).bold()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.scriptBlue))
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                }
                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }.font(.avenirBody)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .onAppear { focused = true }
    }
}

// MARK: - Restore picker sheet
struct RestorePickerSheet: View {
    let backups: [BackupEntry]
    let onSelect: (BackupEntry) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if backups.isEmpty {
                    VStack(spacing: 16) {
                        Spacer()
                        Image(systemName: "externaldrive.badge.xmark")
                            .font(.system(size: 52)).foregroundStyle(.secondary)
                        Text("No Saved Backups")
                            .font(.avenirTitle2).fontWeight(.bold)
                        Text("Create a backup first using \"Save Backup to Device\".")
                            .font(.avenirBody).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center).padding(.horizontal, 32)
                        Spacer()
                    }
                } else {
                    List {
                        Section {
                            Text("Tap a backup to restore it. This will replace ALL current data.")
                                .font(.avenirCaption).foregroundStyle(.secondary)
                        }
                        Section(header: Text("Available Backups").font(.avenirBody)) {
                            ForEach(backups) { entry in
                                Button {
                                    onSelect(entry)
                                    dismiss()
                                } label: {
                                    HStack(spacing: 14) {
                                        Image(systemName: "externaldrive.fill")
                                            .font(.title3)
                                            .foregroundColor(.recipientGreen)
                                            .frame(width: 32)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(entry.name)
                                                .font(.avenirHeadline)
                                                .foregroundColor(.primary)
                                            Text(entry.formattedDate)
                                                .font(.avenirCaption)
                                                .foregroundStyle(.secondary)
                                            Text(entry.formattedSize)
                                                .font(.avenirCaption2)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                    .padding(.vertical, 4)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Choose Backup to Restore")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }.font(.avenirBody)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}
