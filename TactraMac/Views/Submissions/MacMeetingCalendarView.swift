// TactraMac/Views/Submissions/MacMeetingCalendarView.swift — 24 Mar 2026 mac a2
import SwiftUI
import EventKit
import SwiftData

struct MacMeetingCalendarView: View {
    let submission: Submission
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var title: String = ""
    @State private var location: String = ""
    @State private var notes: String = ""
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Date().addingTimeInterval(3600)
    @State private var accessGranted: Bool = false
    @State private var accessDenied: Bool = false
    @State private var showingStartPicker = false
    @State private var showingEndPicker = false
    @State private var showingCalendarPicker = false
    @State private var showingAlert1Picker = false
    @State private var showingAlert2Picker = false
    @State private var isSaving: Bool = false
    @State private var saveSuccess: Bool = false
    @State private var saveError: String? = nil
    @State private var alert1Minutes: Int = 60
    @State private var alert2Minutes: Int = 10
    @State private var availableCalendars: [EKCalendar] = []
    @State private var selectedCalendar: EKCalendar?

    private let alertOptions: [(label: String, minutes: Int)] = [
        ("None", -1),
        ("At time of event", 0),
        ("5 minutes before", 5),
        ("10 minutes before", 10),
        ("15 minutes before", 15),
        ("30 minutes before", 30),
        ("1 hour before", 60),
        ("2 hours before", 120),
        ("1 day before", 1440),
        ("2 days before", 2880)
    ]

    private let store = EKEventStore()

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button("Cancel") { dismiss() }
                    .font(.avenirBody).foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                    .buttonStyle(.plain)
                Spacer()
                Text("Add to Calendar")
                    .font(.avenirHeadline).foregroundColor(.primary)
                Spacer()
                Button("Save") { saveEvent() }
                    .disabled(!accessGranted || isSaving)
                    .font(.avenirBody).bold()
                    .foregroundColor(accessGranted ? .dashboardGold : .secondary)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10)
                        .fill(accessGranted ? Color.dashboardGold.opacity(0.15) : Color.secondary.opacity(0.1)))
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
            Divider()

            if accessDenied {
                VStack(spacing: 16) {
                    Image(systemName: "calendar.badge.exclamationmark")
                        .font(.system(size: 48)).foregroundColor(.orange)
                    Text("Calendar Access Required")
                        .font(.avenirTitle2)
                    Text("Please grant calendar access in System Settings → Privacy & Security → Calendars.")
                        .font(.avenirBody).foregroundColor(.secondary)
                        .multilineTextAlignment(.center).padding(.horizontal, 40)
                    Button("Open System Settings") {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
                    }
                    .font(.avenirBody).foregroundColor(.scriptBlue).buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(24)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        MacFormSection(title: "Meeting Details") {
                            MacFormRow(label: "Title") {
                                TextField("Meeting title", text: $title)
                                    .font(.avenirBody).multilineTextAlignment(.trailing)
                            }
                            Divider().padding(.leading, 16)
                            Button { showingCalendarPicker.toggle() } label: {
                                MacFormRow(label: "Calendar") {
                                    HStack(spacing: 4) {
                                        Text(selectedCalendar?.title ?? "Default")
                                            .font(.avenirBody)
                                            .foregroundColor(.dashboardGold)
                                        Image(systemName: showingCalendarPicker ? "chevron.up" : "chevron.right")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .popover(isPresented: $showingCalendarPicker, arrowEdge: .trailing) {
                                calendarPickerList()
                            }
                            Divider().padding(.leading, 16)
                            MacFormRow(label: "Location") {
                                TextField("Optional", text: $location)
                                    .font(.avenirBody).multilineTextAlignment(.trailing)
                            }
                        }

                        MacFormSection(title: "Time") {
                            Button { showingStartPicker.toggle() } label: {
                                MacFormRow(label: "Starts") {
                                    Text(startDate.formatted(date: .abbreviated, time: .shortened))
                                        .font(.avenirBody).foregroundColor(.dashboardGold)
                                }
                                .frame(maxWidth: .infinity).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .popover(isPresented: $showingStartPicker, arrowEdge: .trailing) {
                                DatePicker("", selection: $startDate, displayedComponents: [.date, .hourAndMinute])
                                    .datePickerStyle(.graphical)
                                    .labelsHidden()
                                    .padding(12)
                                    .onChange(of: startDate) { _, new in
                                        if endDate < new { endDate = new.addingTimeInterval(3600) }
                                    }
                            }
                            Divider().padding(.leading, 16)
                            Button { showingEndPicker.toggle() } label: {
                                MacFormRow(label: "Ends") {
                                    Text(endDate.formatted(date: .abbreviated, time: .shortened))
                                        .font(.avenirBody).foregroundColor(.dashboardGold)
                                }
                                .frame(maxWidth: .infinity).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .popover(isPresented: $showingEndPicker, arrowEdge: .trailing) {
                                DatePicker("", selection: $endDate, in: startDate..., displayedComponents: [.date, .hourAndMinute])
                                    .datePickerStyle(.graphical)
                                    .labelsHidden()
                                    .padding(12)
                            }
                        }

                        MacFormSection(title: "Alerts") {
                            Button { showingAlert1Picker.toggle() } label: {
                                MacFormRow(label: "Alert 1") {
                                    HStack(spacing: 4) {
                                        Text(alertLabel(for: alert1Minutes))
                                            .font(.avenirBody)
                                            .foregroundColor(.dashboardGold)
                                        Image(systemName: showingAlert1Picker ? "chevron.up" : "chevron.right")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .popover(isPresented: $showingAlert1Picker, arrowEdge: .trailing) {
                                alertPickerList(selection: $alert1Minutes, isPresented: $showingAlert1Picker)
                            }
                            Divider().padding(.leading, 16)
                            Button { showingAlert2Picker.toggle() } label: {
                                MacFormRow(label: "Alert 2") {
                                    HStack(spacing: 4) {
                                        Text(alertLabel(for: alert2Minutes))
                                            .font(.avenirBody)
                                            .foregroundColor(.dashboardGold)
                                        Image(systemName: showingAlert2Picker ? "chevron.up" : "chevron.right")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .popover(isPresented: $showingAlert2Picker, arrowEdge: .trailing) {
                                alertPickerList(selection: $alert2Minutes, isPresented: $showingAlert2Picker)
                            }
                        }

                        MacFormSection(title: "Notes") {
                            TextEditor(text: $notes)
                                .font(.avenirBody)
                                .frame(minHeight: 80)
                                .padding(12)
                        }

                        if let error = saveError {
                            Text(error).font(.avenirCaption).foregroundColor(.red)
                                .padding(.horizontal, 16)
                        }

                        if saveSuccess {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                                Text("Added to Calendar").font(.avenirBody).foregroundColor(.green)
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                    .padding(24)
                }
            }
        }
        .frame(minWidth: 460, minHeight: 480)
        .onAppear { requestAccess(); prefill() }
    }

    private func prefill() {
        let scriptTitle = submission.script?.title ?? "Untitled"
        let recipientName = submission.recipient?.name ?? "Unknown"
        let company = submission.recipient?.company ?? ""

        title = "Meeting: \(scriptTitle) with \(recipientName)"
        if !company.isEmpty { title += " (\(company))" }

        var noteLines = ["Script: \(scriptTitle)", "With: \(recipientName)"]
        if !company.isEmpty { noteLines.append("Company: \(company)") }
        if let method = submission.method { noteLines.append("Submitted via: \(method)") }
        if let submitted = submission.submittedDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            noteLines.append("Submitted: \(formatter.string(from: submitted))")
        }

        if let submissionNotes = submission.notes, !submissionNotes.isEmpty {
            let sorted = submissionNotes.sorted { ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) }
            noteLines.append("\n--- Submission Notes ---")
            for note in sorted {
                if let text = note.content, !text.isEmpty {
                    let dateStr: String
                    if let date = note.createdAt {
                        let formatter = DateFormatter()
                        formatter.dateStyle = .short
                        dateStr = formatter.string(from: date)
                    } else {
                        dateStr = ""
                    }
                    noteLines.append(dateStr.isEmpty ? text : "[\(dateStr)] \(text)")
                }
            }
        }

        notes = noteLines.joined(separator: "\n")

        // Default to 9am tomorrow
        let cal = Calendar.current
        let tomorrow = cal.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        startDate = cal.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow) ?? tomorrow
        endDate = cal.date(byAdding: .hour, value: 1, to: startDate) ?? startDate
    }

    private func requestAccess() {
        store.requestFullAccessToEvents { granted, _ in
            DispatchQueue.main.async {
                if granted {
                    accessGranted = true
                    loadCalendars()
                } else {
                    accessDenied = true
                }
            }
        }
    }

    private func loadCalendars() {
        let calendars = store.calendars(for: .event).filter { $0.allowsContentModifications }
        availableCalendars = calendars
        if let existingSelection = selectedCalendar,
           calendars.contains(where: { $0.calendarIdentifier == existingSelection.calendarIdentifier }) {
            return
        }
        selectedCalendar = store.defaultCalendarForNewEvents ?? calendars.first
    }

    private func alertLabel(for minutes: Int) -> String {
        alertOptions.first(where: { $0.minutes == minutes })?.label ?? "None"
    }

    @ViewBuilder
    private func calendarPickerList() -> some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(availableCalendars, id: \.calendarIdentifier) { calendar in
                    Button {
                        selectedCalendar = calendar
                        showingCalendarPicker = false
                    } label: {
                        HStack {
                            Text(calendar.title)
                                .font(.avenirBody)
                                .foregroundColor(.primary)
                            Spacer()
                            if selectedCalendar?.calendarIdentifier == calendar.calendarIdentifier {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.dashboardGold)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if calendar.calendarIdentifier != availableCalendars.last?.calendarIdentifier {
                        Divider()
                    }
                }
            }
        }
        .frame(width: 260, height: 220)
    }

    @ViewBuilder
    private func alertPickerList(selection: Binding<Int>, isPresented: Binding<Bool>) -> some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(alertOptions, id: \.minutes) { option in
                    Button {
                        selection.wrappedValue = option.minutes
                        isPresented.wrappedValue = false
                    } label: {
                        HStack {
                            Text(option.label)
                                .font(.avenirBody)
                                .foregroundColor(.primary)
                            Spacer()
                            if selection.wrappedValue == option.minutes {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.dashboardGold)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if option.minutes != alertOptions.last?.minutes {
                        Divider()
                    }
                }
            }
        }
        .frame(width: 240, height: 280)
    }

    private func saveEvent() {
        isSaving = true
        saveError = nil
        let event = EKEvent(eventStore: store)
        event.title = title
        event.location = location.isEmpty ? nil : location
        event.notes = notes.isEmpty ? nil : notes
        event.startDate = startDate
        event.endDate = endDate
        event.calendar = selectedCalendar ?? store.defaultCalendarForNewEvents
        var alarms: [EKAlarm] = []
        if alert1Minutes >= 0 {
            alarms.append(EKAlarm(relativeOffset: TimeInterval(-alert1Minutes * 60)))
        }
        if alert2Minutes >= 0 {
            alarms.append(EKAlarm(relativeOffset: TimeInterval(-alert2Minutes * 60)))
        }
        if !alarms.isEmpty {
            event.alarms = alarms
        }
        do {
            try store.save(event, span: .thisEvent)
            postMeetingTimelineNote()
            saveSuccess = true
            isSaving = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { dismiss() }
        } catch {
            saveError = "Could not save: \(error.localizedDescription)"
            isSaving = false
        }
    }

    private func postMeetingTimelineNote() {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short

        var parts = ["Meeting added to calendar: \(title)"]
        parts.append("Date: \(formatter.string(from: startDate))")
        if !location.isEmpty {
            parts.append("Location: \(location)")
        }

        let note = SubmissionNote(
            content: parts.joined(separator: "\n"),
            createdAt: Date(),
            noteType: "general"
        )
        modelContext.insert(note)
        note.submission = submission
        if submission.notes == nil {
            submission.notes = []
        }
        submission.notes?.append(note)
        submission.updateActivity()
        try? modelContext.save()
    }
}
