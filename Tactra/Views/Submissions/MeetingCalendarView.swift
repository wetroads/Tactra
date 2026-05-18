// Tactra/Views/Submissions/MeetingCalendarView.swift — 24 Apr 2026 a9
import SwiftUI
import EventKit
import EventKitUI
import MapKit
import Combine
import SwiftData

// MARK: - Address Autocomplete

class AddressSearchCompleter: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var suggestions: [String] = []
    private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest]
    }

    func search(query: String) {
        if query.isEmpty {
            suggestions = []
        } else {
            completer.queryFragment = query
        }
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        suggestions = completer.results.map { result in
            result.subtitle.isEmpty ? result.title : "\(result.title), \(result.subtitle)"
        }
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        suggestions = []
    }
}

// MARK: - Main View

struct MeetingCalendarView: View {
    let submission: Submission
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var title: String = ""
    @State private var location: String = ""
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Date()
    @State private var notes: String = ""
    @State private var showingEventEditor = false
    @State private var eventAdded = false

    // Alert offsets in minutes — default 60 mins and 10 mins
    @State private var alert1Minutes: Int = 60
    @State private var alert2Minutes: Int = 10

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

    // Permission states
    @State private var calendarPermission: EKAuthorizationStatus = .notDetermined
    @State private var hasCheckedPermission = false

    // Calendar picker
    @State private var availableCalendars: [EKCalendar] = []
    @State private var selectedCalendar: EKCalendar?
    @State private var selectedCalendarID: String = ""
    @State private var showingCalendarSheet = false

    // Address autocomplete
    @StateObject private var addressCompleter = AddressSearchCompleter()
    @State private var showingAddressSuggestions = false

    @StateObject private var eventStoreHolder = EventStoreHolder()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {

                    // MARK: Header
                    VStack(spacing: 8) {
                        Image(systemName: "calendar.badge.plus")
                            .font(.system(size: 36))
                            .foregroundColor(.dashboardGold)
                        Text("Add Meeting to Calendar")
                            .font(.avenirTitle2)
                            .foregroundColor(.primary)
                            .multilineTextAlignment(.center)
                        Text("Details prefilled from your submission. Adjust as needed.")
                            .font(.avenirSubheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 8)
                    .padding(.horizontal, 24)

                    // MARK: Permission banner
                    if calendarPermission == .denied || calendarPermission == .restricted {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                Text("Calendar Access Required")
                                    .font(.avenirHeadline)
                            }
                            Text("Tactra needs access to your calendar to add meeting events.")
                                .font(.avenirCaption)
                                .foregroundStyle(.secondary)
                            Button {
                                openSettings()
                            } label: {
                                Label("Open Settings", systemImage: "gear")
                                    .font(.avenirBody)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Capsule().fill(Color.orange))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color.orange.opacity(0.1)))
                        .padding(.horizontal, 16)
                    }

                    // MARK: Meeting Details
                    if calendarPermission == .fullAccess || calendarPermission == .writeOnly || calendarPermission == .notDetermined {
                        VStack(spacing: 0) {
                            meetingRow(label: "Start") {
                                DatePicker("", selection: $startDate, in: Date()...)
                                    .labelsHidden()
                                    .font(.avenirBody)
                                    .onChange(of: startDate) { _, newStart in
                                        endDate = newStart.addingTimeInterval(3600)
                                    }
                            }
                            Divider().padding(.leading, 16)
                            meetingRow(label: "End") {
                                DatePicker("", selection: $endDate, in: startDate...)
                                    .labelsHidden()
                                    .font(.avenirBody)
                            }
                            Divider().padding(.leading, 16)
                            meetingRow(label: "Title") {
                                TextField("Meeting title", text: $title)
                                    .font(.avenirBody)
                                    .multilineTextAlignment(.trailing)
                            }
                            Divider().padding(.leading, 16)
                            meetingRow(label: "Calendar") {
                                Button {
                                    refreshCalendarSelection()
                                    showingCalendarSheet = true
                                } label: {
                                    HStack(spacing: 6) {
                                        Text(displayCalendarTitle)
                                            .font(.avenirBody)
                                            .foregroundColor(.dashboardGold)
                                            .lineLimit(1)
                                        Image(systemName: "chevron.right")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                            Divider().padding(.leading, 16)
                            meetingRow(label: "Location") {
                                TextField("Optional", text: $location)
                                    .font(.avenirBody)
                                    .multilineTextAlignment(.trailing)
                                    .onChange(of: location) { _, newValue in
                                        addressCompleter.search(query: newValue)
                                        showingAddressSuggestions = !newValue.isEmpty && !addressCompleter.suggestions.isEmpty
                                    }
                            }
                            if showingAddressSuggestions && !addressCompleter.suggestions.isEmpty {
                                Divider().padding(.leading, 16)
                                ForEach(addressCompleter.suggestions.prefix(3), id: \.self) { suggestion in
                                    Button {
                                        location = suggestion
                                        showingAddressSuggestions = false
                                        addressCompleter.suggestions = []
                                    } label: {
                                        HStack {
                                            Image(systemName: "mappin.circle").foregroundStyle(.secondary)
                                            Text(suggestion).font(.avenirBody).foregroundStyle(.primary)
                                            Spacer()
                                        }
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                    }
                                    .buttonStyle(.plain)
                                    if suggestion != addressCompleter.suggestions.prefix(3).last {
                                        Divider().padding(.leading, 16)
                                    }
                                }
                            }
                        }
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
                        .padding(.horizontal, 16)

                        meetingPrimaryAction

                        // MARK: Alerts
                        VStack(spacing: 0) {
                            Picker("Alert 1", selection: $alert1Minutes) {
                                ForEach(alertOptions, id: \.minutes) { option in
                                    Text(option.label).tag(option.minutes)
                                }
                            }
                            .pickerStyle(.navigationLink)
                            .font(.avenirBody)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 4)
                            Divider().padding(.leading, 16)
                            Picker("Alert 2", selection: $alert2Minutes) {
                                ForEach(alertOptions, id: \.minutes) { option in
                                    Text(option.label).tag(option.minutes)
                                }
                            }
                            .pickerStyle(.navigationLink)
                            .font(.avenirBody)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 4)
                        }
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
                        .padding(.horizontal, 16)

                        // MARK: Notes
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Notes")
                                .font(.avenirCaption)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 16)
                                .padding(.top, 12)
                            TextEditor(text: $notes)
                                .font(.avenirBody)
                                .frame(minHeight: 100)
                                .padding(.horizontal, 12)
                                .padding(.bottom, 12)
                        }
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
                        .padding(.horizontal, 16)
                    }

                    Spacer(minLength: 32)
                }
                .padding(.top, 16)
            }
            .navigationTitle("Meeting")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody.bold())
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                        .controlSize(.regular)
                }
            }
            .sheet(isPresented: $showingEventEditor) {
                CalendarEventEditor(
                    eventStore: eventStoreHolder.store,
                    title: title,
                    location: location,
                    startDate: startDate,
                    endDate: endDate,
                    notes: notes,
                    selectedCalendar: resolvedSelectedCalendar,
                    alert1Minutes: alert1Minutes,
                    alert2Minutes: alert2Minutes,
                    onAdd: {
                        eventAdded = true
                        showingEventEditor = false
                        postMeetingTimelineNote()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            dismiss()
                        }
                    },
                    onCancel: {
                        showingEventEditor = false
                    }
                )
            }
            .sheet(isPresented: $showingCalendarSheet) {
                NavigationStack {
                    List(availableCalendars, id: \.calendarIdentifier) { calendar in
                        Button {
                            selectCalendar(calendar)
                            showingCalendarSheet = false
                        } label: {
                            HStack {
                                Text(calendar.title)
                                    .font(.avenirBody)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if selectedCalendarID == calendar.calendarIdentifier {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.dashboardGold)
                                }
                            }
                        }
                    }
                    .navigationTitle("Calendar")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Done") { showingCalendarSheet = false }
                                .font(.avenirBody.bold())
                                .buttonStyle(.borderedProminent)
                                .buttonBorderShape(.capsule)
                                .tint(.scriptBlue)
                        }
                    }
                }
                .presentationDetents([.medium, .large])
            }
            .onAppear {
                prefillDetails()
                checkCalendarPermission()
                refreshCalendarSelection()
            }
            .onChange(of: selectedCalendarID) { _, newValue in
                if let matched = availableCalendars.first(where: { $0.calendarIdentifier == newValue }) {
                    selectedCalendar = matched
                }
            }
            .onChange(of: availableCalendars.count) { _, _ in
                syncSelectedCalendarDisplay()
            }
            .onChange(of: calendarPermission) { _, newValue in
                if newValue == .fullAccess || newValue == .writeOnly {
                    refreshCalendarSelection()
                }
            }
        }
    }

    @ViewBuilder
    private func meetingRow<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(label)
                .font(.avenirBody)
                .foregroundColor(.primary)
            Spacer()
            content()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: - Helpers

    private func prefillDetails() {
        let scriptTitle = submission.script?.title ?? "Untitled"
        let recipientName = submission.recipient?.name ?? "Unknown"
        let company = submission.recipient?.company ?? ""

        title = "Meeting: \(scriptTitle) with \(recipientName)"
        if !company.isEmpty { title += " (\(company))" }

        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date())) ?? Date()
        var components = calendar.dateComponents([.year, .month, .day], from: tomorrow)
        components.hour = 10
        components.minute = 0
        startDate = calendar.date(from: components) ?? tomorrow
        endDate = startDate.addingTimeInterval(3600)

        var noteLines = ["Script: \(scriptTitle)", "With: \(recipientName)"]
        if !company.isEmpty { noteLines.append("Company: \(company)") }
        if let method = submission.method { noteLines.append("Submitted via: \(method)") }
        if let submitted = submission.submittedDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            noteLines.append("Submitted: \(formatter.string(from: submitted))")
        }

        // Append any submission notes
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
    }

    private func checkCalendarPermission() {
        let status = EKEventStore.authorizationStatus(for: .event)
        calendarPermission = status

        switch status {
        case .notDetermined:
            eventStoreHolder.store.requestFullAccessToEvents { granted, _ in
                DispatchQueue.main.async {
                    calendarPermission = EKEventStore.authorizationStatus(for: .event)
                    if granted { refreshCalendarSelection() }
                }
            }
        case .fullAccess, .writeOnly:
            refreshCalendarSelection()
            if status == .writeOnly {
                eventStoreHolder.store.requestFullAccessToEvents { granted, _ in
                    DispatchQueue.main.async {
                        calendarPermission = EKEventStore.authorizationStatus(for: .event)
                        if granted { refreshCalendarSelection() }
                    }
                }
            }
        case .denied, .restricted:
            break
        @unknown default:
            break
        }
    }

    private func loadCalendars() {
        let calendars = eventStoreHolder.store.calendars(for: .event).filter { $0.allowsContentModifications }
        availableCalendars = calendars
        syncSelectedCalendarDisplay()
    }

    private func loadCalendarsIfNeeded(retryCount: Int = 3) {
        loadCalendars()
        guard availableCalendars.isEmpty, retryCount > 0 else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            loadCalendarsIfNeeded(retryCount: retryCount - 1)
        }
    }

    private func refreshCalendarSelection(retryCount: Int = 6) {
        syncSelectedCalendarDisplay()
        loadCalendarsIfNeeded(retryCount: retryCount)

        guard (availableCalendars.isEmpty || displayCalendarTitle == "Calendar"), retryCount > 0 else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            refreshCalendarSelection(retryCount: retryCount - 1)
        }
    }

    private func selectCalendar(_ calendar: EKCalendar) {
        selectedCalendarID = calendar.calendarIdentifier
        selectedCalendar = calendar
    }

    private func syncSelectedCalendarDisplay() {
        let calendars = availableCalendars

        if let selectedCalendar,
           let matched = calendars.first(where: { $0.calendarIdentifier == selectedCalendar.calendarIdentifier }) {
            self.selectedCalendar = matched
            selectedCalendarID = matched.calendarIdentifier
            return
        }

        if let matchedByID = calendars.first(where: { $0.calendarIdentifier == selectedCalendarID }) {
            selectedCalendar = matchedByID
            selectedCalendarID = matchedByID.calendarIdentifier
            return
        }

        if let defaultCalendar = eventStoreHolder.store.defaultCalendarForNewEvents ?? calendars.first {
            selectedCalendar = defaultCalendar
            selectedCalendarID = defaultCalendar.calendarIdentifier
            return
        }

        selectedCalendar = nil
        selectedCalendarID = ""
    }

    private var displayCalendarTitle: String {
        if let matchedByID = availableCalendars.first(where: { $0.calendarIdentifier == selectedCalendarID }) {
            return matchedByID.title
        }
        if let selectedCalendar {
            return selectedCalendar.title
        }
        if let defaultCalendar = eventStoreHolder.store.defaultCalendarForNewEvents {
            return defaultCalendar.title
        }
        if let firstCalendar = availableCalendars.first {
            return firstCalendar.title
        }
        return "Calendar"
    }

    private var resolvedSelectedCalendar: EKCalendar? {
        if let matched = availableCalendars.first(where: { $0.calendarIdentifier == selectedCalendarID }) {
            return matched
        }
        return selectedCalendar ?? eventStoreHolder.store.defaultCalendarForNewEvents
    }

    @ViewBuilder
    private var meetingPrimaryAction: some View {
        if eventAdded {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill").foregroundColor(.recipientGreen)
                Text("Meeting added to calendar!")
                    .font(.avenirBody)
                    .foregroundColor(.recipientGreen)
            }
            .padding(.vertical, 8)
        } else {
            Button {
                addToCalendar()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "calendar.badge.plus")
                    Text("Add to Calendar").font(.avenirHeadline)
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Capsule().fill(Color.dashboardGold))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
        }
    }

    private func addToCalendar() {
        showingEventEditor = true
    }

    private func postMeetingTimelineNote() {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        var parts = ["Meeting added to calendar: \(title)"]
        parts.append("Date: \(formatter.string(from: startDate))")
        if !location.isEmpty { parts.append("Location: \(location)") }
        let content = parts.joined(separator: "\n")
        let note = SubmissionNote(content: content, createdAt: Date(), noteType: "general")
        modelContext.insert(note)
        note.submission = submission
        if submission.notes == nil { submission.notes = [] }
        submission.notes?.append(note)
        submission.updateActivity()
        try? modelContext.save()
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - Native Calendar Editor

struct CalendarEventEditor: UIViewControllerRepresentable {
    let eventStore: EKEventStore
    let title: String
    let location: String
    let startDate: Date
    let endDate: Date
    let notes: String
    let selectedCalendar: EKCalendar?
    let alert1Minutes: Int
    let alert2Minutes: Int
    let onAdd: () -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let event = EKEvent(eventStore: eventStore)
        event.title = title
        event.location = location.isEmpty ? nil : location
        event.startDate = startDate
        event.endDate = endDate
        event.notes = notes
        if UIDevice.current.userInterfaceIdiom == .pad,
           let selectedCalendar,
           let calendar = eventStore.calendar(withIdentifier: selectedCalendar.calendarIdentifier) {
            event.calendar = calendar
        } else {
            event.calendar = selectedCalendar ?? eventStore.defaultCalendarForNewEvents
        }

        var alarms: [EKAlarm] = []
        if alert1Minutes >= 0 {
            alarms.append(EKAlarm(relativeOffset: TimeInterval(-alert1Minutes * 60)))
        }
        if alert2Minutes >= 0 {
            alarms.append(EKAlarm(relativeOffset: TimeInterval(-alert2Minutes * 60)))
        }
        if !alarms.isEmpty { event.alarms = alarms }

        let controller = EKEventEditViewController()
        if UIDevice.current.userInterfaceIdiom == .pad {
            controller.eventStore = eventStore
            controller.event = event
        } else {
            controller.event = event
            controller.eventStore = eventStore
        }
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: EKEventEditViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, EKEventEditViewDelegate {
        var parent: CalendarEventEditor
        init(_ parent: CalendarEventEditor) { self.parent = parent }

        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            switch action {
            case .saved: parent.onAdd()
            case .canceled, .deleted: parent.onCancel()
            @unknown default: parent.onCancel()
            }
        }
    }
}

// MARK: - Stable EKEventStore holder
final class EventStoreHolder: ObservableObject {
    let store = EKEventStore()
}
