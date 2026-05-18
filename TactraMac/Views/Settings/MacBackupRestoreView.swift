// TactraMac/Views/Settings/MacBackupRestoreView.swift — 28 Mar 2026 mac a5
import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct MacBackupRestoreView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var backupManager = BackupManager()

    @State private var backups: [BackupEntry] = []
    @State private var newBackupName = ""
    @State private var showingNameField = false
    @State private var showingExporter = false
    @State private var showingImporter = false
    @State private var exportData: Data?
    @State private var entryToDelete: BackupEntry?
    @State private var entryToRestore: BackupEntry?
    @State private var showingErrorSheet = false
    @State private var showingSuccessSheet = false
    @FocusState private var nameFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // Export / Import
                MacFormSection(title: "Transfer") {
                    Button {
                        exportData = backupManager.exportData(modelContext: modelContext)
                        if exportData != nil { showingExporter = true }
                    } label: {
                        Label("Export Backup to File", systemImage: "arrow.up.doc")
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.recipientGreen))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 12).padding(.top, 12).padding(.bottom, 6)

                    Button {
                        showingImporter = true
                    } label: {
                        Label("Restore Backup from File", systemImage: "arrow.down.doc")
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 12).padding(.bottom, 12)
                }

                // Save backup
                MacFormSection(title: "Local Backups") {
                    if showingNameField {
                        HStack(spacing: 8) {
                            TextField("Backup name...", text: $newBackupName)
                                .textFieldStyle(.roundedBorder)
                                .font(.avenirBody)
                                .focused($nameFocused)
                                .onSubmit { saveBackup() }
                            Button {
                                saveBackup()
                            } label: {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.dashboardGold).font(.title3)
                            }
                            .buttonStyle(.plain)
                            .disabled(newBackupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            Button {
                                newBackupName = ""
                                showingNameField = false
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary).font(.title3)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 12)
                    } else {
                        Button {
                            showingNameField = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { nameFocused = true }
                        } label: {
                            Label("Save New Backup", systemImage: "plus.circle.fill")
                                .font(.avenirBody)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.recipientGreen))
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 12).padding(.vertical, 12)
                    }

                    if !backups.isEmpty {
                        Divider().padding(.leading, 16)
                        ForEach(backups) { entry in
                            VStack(spacing: 0) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(entry.name)
                                            .font(.avenirBody).foregroundColor(.primary)
                                        HStack(spacing: 8) {
                                            Text(entry.formattedDate)
                                                .font(.avenirCaption).foregroundColor(.secondary)
                                            Text("·").foregroundColor(.secondary)
                                            Text(entry.formattedSize)
                                                .font(.avenirCaption).foregroundColor(.secondary)
                                        }
                                    }
                                    Spacer()
                                    HStack(spacing: 8) {
                                        Button {
                                            entryToRestore = entry
                                        } label: {
                                            Label("Restore", systemImage: "arrow.uturn.backward")
                                                .labelStyle(.titleAndIcon)
                                                .font(.avenirCaption)
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 12).padding(.vertical, 6)
                                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.scriptBlue))
                                        }
                                        .buttonStyle(.plain)
                                        Button {
                                            entryToDelete = entry
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                                .labelStyle(.titleAndIcon)
                                                .font(.avenirCaption)
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 12).padding(.vertical, 6)
                                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.red))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                if entry.id != backups.last?.id { Divider().padding(.leading, 16) }
                            }
                        }
                    } else if !showingNameField {
                        Divider().padding(.leading, 16)
                        Text("No local backups yet.")
                            .font(.avenirBody).foregroundColor(.secondary)
                            .padding(.horizontal, 16).padding(.vertical, 12)
                    }
                }

                // Warning
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.orange)
                    Text("Restoring a backup will replace all current data. This cannot be undone.")
                        .font(.avenirCaption).foregroundColor(.secondary)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 10)
                    .fill(Color.orange.opacity(0.08))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.orange.opacity(0.2), lineWidth: 1)))
            }
            .padding(24)
        }
        .navigationTitle("Backup & Restore")
        .onAppear { refreshBackups() }
        .fileExporter(
            isPresented: $showingExporter,
            document: BackupDocument(data: exportData ?? Data()),
            contentType: .json,
            defaultFilename: "Tactra_\(formattedTimestamp())"
        ) { result in
            if case .failure(let e) = result {
                backupManager.errorMessage = e.localizedDescription
                backupManager.showError = true
            } else {
                backupManager.successMessage = "Exported successfully."
                backupManager.showSuccess = true
            }
        }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url): backupManager.importData(from: url, modelContext: modelContext); refreshBackups()
            case .failure(let e): backupManager.errorMessage = e.localizedDescription; backupManager.showError = true
            }
        }
        .sheet(item: $entryToDelete) { entry in
            MacConfirmSheet(
                title: "Delete Backup",
                message: "Delete \"\(entry.name)\"? This cannot be undone.",
                confirmLabel: "Delete",
                confirmColor: .red,
                icon: "trash"
            ) {
                backupManager.deleteBackup(entry)
                refreshBackups()
            }
        }
        .sheet(item: $entryToRestore) { entry in
            MacConfirmSheet(
                title: "Restore Backup",
                message: "Restore \"\(entry.name)\"?\n\nAll current data will be replaced. This cannot be undone.",
                confirmLabel: "Restore",
                confirmColor: .scriptBlue,
                icon: "arrow.uturn.backward"
            ) {
                backupManager.restoreBackup(entry, modelContext: modelContext)
                refreshBackups()
            }
        }
        .sheet(isPresented: $showingErrorSheet) {
            MacConfirmSheet(
                title: "Error",
                message: backupManager.errorMessage,
                confirmLabel: "OK",
                confirmColor: .red,
                icon: "exclamationmark.triangle.fill"
            ) {}
        }
        .sheet(isPresented: $showingSuccessSheet) {
            MacConfirmSheet(
                title: "Success",
                message: backupManager.successMessage,
                confirmLabel: "OK",
                confirmColor: .recipientGreen,
                icon: "checkmark.circle.fill"
            ) {}
        }
        .onChange(of: backupManager.showError) { _, val in if val { backupManager.showError = false; showingErrorSheet = true } }
        .onChange(of: backupManager.showSuccess) { _, val in if val { backupManager.showSuccess = false; showingSuccessSheet = true } }
    }

    private func saveBackup() {
        let name = newBackupName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        backupManager.saveBackup(name: name, modelContext: modelContext)
        newBackupName = ""
        showingNameField = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { refreshBackups() }
    }

    private func refreshBackups() {
        backups = backupManager.availableBackups()
    }

    private func formattedTimestamp() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd_HHmmss"
        return f.string(from: Date())
    }
}
