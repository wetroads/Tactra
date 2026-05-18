import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import Combine

// MARK: - Backup metadata
struct BackupEntry: Identifiable, Comparable {
    let id = UUID()
    let name: String
    let url: URL
    let date: Date
    let fileSize: Int64

    static func < (lhs: BackupEntry, rhs: BackupEntry) -> Bool {
        lhs.date > rhs.date // newest first
    }

    var formattedSize: String {
        let kb = Double(fileSize) / 1024
        if kb < 1024 { return String(format: "%.1f KB", kb) }
        return String(format: "%.1f MB", kb / 1024)
    }

    var formattedDate: String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: date)
    }
}

class BackupManager: ObservableObject {
    @Published var showError = false
    @Published var errorMessage = ""
    @Published var showSuccess = false
    @Published var successMessage = ""

    // MARK: - Local backup directory
    private var backupDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("Backups", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: - List available backups
    func availableBackups() -> [BackupEntry] {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: backupDirectory,
            includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey],
            options: .skipsHiddenFiles
        ) else { return [] }

        return files
            .filter { $0.pathExtension == "json" }
            .compactMap { url -> BackupEntry? in
                let attrs = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
                let date = attrs?.contentModificationDate ?? Date()
                let size = Int64(attrs?.fileSize ?? 0)
                let name = url.deletingPathExtension().lastPathComponent
                return BackupEntry(name: name, url: url, date: date, fileSize: size)
            }
            .sorted()
    }

    // MARK: - Save named backup
    func saveBackup(name: String, modelContext: ModelContext) {
        guard let data = exportData(modelContext: modelContext) else { return }
        let safeName = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Backup_\(formattedTimestamp())"
            : name.trimmingCharacters(in: .whitespacesAndNewlines)
        let url = backupDirectory.appendingPathComponent("\(safeName).json")
        do {
            try data.write(to: url, options: .atomic)
            DispatchQueue.main.async {
                self.successMessage = "Backup \"\(safeName)\" saved successfully."
                self.showSuccess = true
            }
        } catch {
            DispatchQueue.main.async {
                self.errorMessage = "Failed to save backup: \(error.localizedDescription)"
                self.showError = true
            }
        }
    }

    // MARK: - Delete a backup
    func deleteBackup(_ entry: BackupEntry) {
        try? FileManager.default.removeItem(at: entry.url)
    }

    // MARK: - Restore from backup entry
    func restoreBackup(_ entry: BackupEntry, modelContext: ModelContext) {
        importData(from: entry.url, modelContext: modelContext)
    }

    // MARK: - Export to share sheet
    func exportData(modelContext: ModelContext) -> Data? {
        do {
            let scripts    = try modelContext.fetch(FetchDescriptor<Script>())
            let recipients = try modelContext.fetch(FetchDescriptor<Recipient>())
            let submissions = try modelContext.fetch(FetchDescriptor<Submission>())
            let notes      = try modelContext.fetch(FetchDescriptor<SubmissionNote>())

            let backup: [String: Any] = [
                "version": "1.0",
                "timestamp": Date().timeIntervalSince1970,
                "scripts": scripts.map { s -> [String: Any] in
                    ["title": s.title ?? "", "format": s.format ?? "",
                     "createdAt": s.createdAt?.timeIntervalSince1970 ?? 0]
                },
                "recipients": recipients.map { r -> [String: Any] in
                    ["name": r.name ?? "", "type": r.type ?? "",
                     "company": r.company ?? "", "email": r.email ?? "", "phone": r.phone ?? "",
                     "links": r.links ?? "", "photoData": r.photoData?.base64EncodedString() ?? ""]
                },
                "submissions": submissions.map { sub -> [String: Any] in
                    var d: [String: Any] = [
                        "scriptTitle":   sub.script?.title ?? "",
                        "recipientName": sub.recipient?.name ?? "",
                        "submittedDate": sub.submittedDate?.timeIntervalSince1970 ?? 0,
                        "method":        sub.method ?? "",
                        "status":        sub.status ?? "",
                        "followUpDays":  sub.followUpDays ?? 30,
                        "followUpDate":  sub.followUpDate?.timeIntervalSince1970 ?? 0,
                        "isArchived":    sub.isArchived ?? false
                    ]
                    if let n = sub.draftNumber { d["draftNumber"] = n }
                    if let dd = sub.draftDate  { d["draftDate"] = dd.timeIntervalSince1970 }
                    return d
                },
                "notes": notes.compactMap { note -> [String: Any]? in
                    guard let sub = note.submission,
                          let idx = submissions.firstIndex(where: { $0.persistentModelID == sub.persistentModelID })
                    else { return nil }
                    return ["content": note.content ?? "",
                            "createdAt": note.createdAt?.timeIntervalSince1970 ?? 0,
                            "noteType": note.noteType ?? "note",
                            "submissionIndex": idx]
                }
            ]
            return try JSONSerialization.data(withJSONObject: backup, options: .prettyPrinted)
        } catch {
            DispatchQueue.main.async {
                self.errorMessage = "Export failed: \(error.localizedDescription)"
                self.showError = true
            }
            return nil
        }
    }

    // MARK: - Import
    func importData(from url: URL, modelContext: ModelContext) {
        guard url.startAccessingSecurityScopedResource() else {
            // Local files don't need security scope — try anyway
            performImport(from: url, modelContext: modelContext)
            return
        }
        defer { url.stopAccessingSecurityScopedResource() }
        performImport(from: url, modelContext: modelContext)
    }

    private func performImport(from url: URL, modelContext: ModelContext) {
        do {
            let data = try Data(contentsOf: url)
            guard let backup = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw NSError(domain: "Backup", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid backup format"])
            }
            try clearAllData(modelContext: modelContext)

            var scriptMap: [String: Script] = [:]
            if let arr = backup["scripts"] as? [[String: Any]] {
                for d in arr {
                    let s = Script(title: d["title"] as? String ?? "", format: d["format"] as? String ?? "")
                    if let ts = d["createdAt"] as? TimeInterval { s.createdAt = Date(timeIntervalSince1970: ts) }
                    modelContext.insert(s)
                    scriptMap[s.title ?? ""] = s
                }
            }

            var recipientMap: [String: Recipient] = [:]
            if let arr = backup["recipients"] as? [[String: Any]] {
                for d in arr {
                    let r = Recipient(name: d["name"] as? String ?? "", type: d["type"] as? String ?? "",
                                     company: d["company"] as? String ?? "", email: d["email"] as? String ?? "",
                                     phone: d["phone"] as? String ?? "", links: d["links"] as? String ?? "",
                                     photoData: (d["photoData"] as? String).flatMap { Data(base64Encoded: $0) })
                    modelContext.insert(r)
                    recipientMap[r.name ?? ""] = r
                }
            }

            try modelContext.save()

            var submissionList: [Submission] = []
            if let arr = backup["submissions"] as? [[String: Any]] {
                for d in arr {
                    let sub = Submission(
                        script: scriptMap[d["scriptTitle"] as? String ?? ""],
                        recipient: recipientMap[d["recipientName"] as? String ?? ""],
                        method: d["method"] as? String ?? "email",
                        status: d["status"] as? String ?? "submitted",
                        followUpDays: d["followUpDays"] as? Int ?? 30
                    )
                    if let ts = d["submittedDate"] as? TimeInterval { sub.submittedDate = Date(timeIntervalSince1970: ts) }
                    if let ts = d["followUpDate"]  as? TimeInterval { sub.followUpDate  = Date(timeIntervalSince1970: ts) }
                    if let n  = d["draftNumber"]  as? Int           { sub.draftNumber   = n }
                    if let ts = d["draftDate"]    as? TimeInterval  { sub.draftDate     = Date(timeIntervalSince1970: ts) }
                    if let a  = d["isArchived"]   as? Bool          { sub.isArchived    = a }
                    modelContext.insert(sub)
                    submissionList.append(sub)
                }
            }

            if let arr = backup["notes"] as? [[String: Any]] {
                for d in arr {
                    guard let idx = d["submissionIndex"] as? Int, idx < submissionList.count else { continue }
                    let note = SubmissionNote(
                        content: d["content"] as? String ?? "",
                        createdAt: (d["createdAt"] as? TimeInterval).map { Date(timeIntervalSince1970: $0) } ?? Date(),
                        noteType: d["noteType"] as? String ?? "note"
                    )
                    note.submission = submissionList[idx]
                    modelContext.insert(note)
                }
            }

            try modelContext.save()
            DispatchQueue.main.async {
                self.successMessage = "Restore completed successfully."
                self.showSuccess = true
            }
        } catch {
            DispatchQueue.main.async {
                self.errorMessage = "Restore failed: \(error.localizedDescription)"
                self.showError = true
            }
        }
    }

    private func clearAllData(modelContext: ModelContext) throws {
        for n in try modelContext.fetch(FetchDescriptor<SubmissionNote>()) { modelContext.delete(n) }
        for s in try modelContext.fetch(FetchDescriptor<Submission>())     { modelContext.delete(s) }
        for r in try modelContext.fetch(FetchDescriptor<Recipient>())      { modelContext.delete(r) }
        for s in try modelContext.fetch(FetchDescriptor<Script>())         { modelContext.delete(s) }
        try modelContext.save()
    }

    private func formattedTimestamp() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd_HHmmss"
        return f.string(from: Date())
    }
}
