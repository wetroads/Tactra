// Tactra/Views/Dashboard/Modals/SnoozeView.swift — 13 Apr 2026 a4
import SwiftUI

struct SnoozeView: View {
    @Environment(\.dismiss) private var dismiss
    let submission: Submission
    let onSnooze: (Date, Int, Bool) -> Void

    @State private var customDate = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
    @State private var showingCustomPicker = false
    @State private var showingArchiveConfirmation = false

    // Default = now + 3 hours, no clamping — rolls into tomorrow naturally
    private var defaultLaterTodayDate: Date {
        Date().addingTimeInterval(3 * 3600)
    }

    // True when the selected time has rolled past midnight into tomorrow
    private var laterIsTomorrow: Bool {
        !Calendar.current.isDateInToday(buildLaterTodayDate())
    }

    @State private var laterTodayHourIndex: Int = 720  // midpoint of 0..<1440 (120 loops × 12 hours)
    @State private var laterTodayMinuteIndex: Int = 3600  // midpoint of 0..<7200 (120 loops × 60 minutes)
    @State private var laterTodayAmPm: Int = 1  // 0=AM, 1=PM

    // The actual hour (1...12) and minute (0...59) from looping indices
    private var laterTodayHour: Int { (laterTodayHourIndex % 12) + 1 }
    private var laterTodayMinute: Int { laterTodayMinuteIndex % 60 }

    private func buildLaterTodayDate() -> Date {
        let hour24 = laterTodayHour % 12 + (laterTodayAmPm == 1 ? 12 : 0)
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour24
        components.minute = laterTodayMinute
        components.second = 0
        let result = calendar.date(from: components) ?? Date()
        // Only rule: no past times — if selected time is in the past, bump to tomorrow
        return result > Date() ? result : result.addingTimeInterval(86400)
    }

    var snoozeOptions: [SnoozeOption] {
        [.laterToday, .tomorrow, .nextWeek, .archive]
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(snoozeOptions, id: \.self) { option in
                        if option == .archive {
                            Button {
                                showingArchiveConfirmation = true
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(option.rawValue)
                                            .font(.avenirHeadline)
                                            .foregroundColor(.red)
                                        Text(option.description)
                                            .font(.avenirCaption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "archivebox")
                                        .foregroundColor(.red)
                                }
                                .padding(.vertical, 4)
                            }

                        } else if option == .laterToday {
                            // Tapping anywhere on the row (or the tick) confirms the snooze
                            Button {
                                onSnooze(buildLaterTodayDate(), 0, false)
                                dismiss()
                            } label: {
                                HStack(alignment: .center, spacing: 8) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(laterIsTomorrow ? "Tomorrow" : "Later")
                                            .font(.avenirHeadline)
                                            .foregroundColor(.primary)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.7)
                                        Text(buildLaterTodayDate().formatted(date: .omitted, time: .shortened))
                                            .font(.avenirCaption)
                                            .foregroundColor(.dashboardGold)
                                    }

                                    Spacer()

                                    // Custom inline drum-roll: Hour | : | Minute | AM/PM
                                    // Minutes use a large looping range (0...143 × 5min steps)
                                    // mapped mod 12 so scrolling wraps naturally both ways.
                                    HStack(spacing: 2) {
                                        Picker("", selection: $laterTodayHourIndex) {
                                            ForEach(0..<1440, id: \.self) { i in
                                                Text("\((i % 12) + 1)").tag(i)
                                            }
                                        }
                                        .pickerStyle(.wheel)
                                        .frame(width: 48, height: 80)
                                        .clipped()

                                        Text(":")
                                            .font(.system(size: 22, weight: .bold))
                                            .foregroundColor(.primary)
                                            .padding(.bottom, 2)

                                        Picker("", selection: $laterTodayMinuteIndex) {
                                            // 7200 entries (120 full loops of 60 steps × 1min)
                                            // centres the selection so user can scroll up or down
                                            ForEach(0..<7200, id: \.self) { i in
                                                Text(String(format: "%02d", i % 60)).tag(i)
                                            }
                                        }
                                        .pickerStyle(.wheel)
                                        .frame(width: 48, height: 80)
                                        .clipped()

                                        Picker("", selection: $laterTodayAmPm) {
                                            Text("AM").tag(0)
                                            Text("PM").tag(1)
                                        }
                                        .pickerStyle(.wheel)
                                        .frame(width: 52, height: 80)
                                        .clipped()
                                    }
                                    .frame(height: 80)

                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.title2)
                                        .foregroundColor(.dashboardGold)
                                        .padding(.leading, 4)
                                }
                                .padding(.vertical, 4)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                        } else {
                            Button {
                                let newDate = option.calculateDate(from: Date())
                                let calendar = Calendar.current
                                let startOfToday = calendar.startOfDay(for: Date())
                                let startOfNewDate = calendar.startOfDay(for: newDate)
                                let components = calendar.dateComponents([.day], from: startOfToday, to: startOfNewDate)
                                let days = max(1, components.day ?? 1)
                                onSnooze(newDate, days, false)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(option.rawValue)
                                        .font(.avenirHeadline)
                                    Text(option.description)
                                        .font(.avenirCaption)
                                        .foregroundColor(.secondary)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }

                Section {
                    Button {
                        showingCustomPicker = true
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Custom Date")
                                    .font(.avenirHeadline)
                                Text("Choose your own date")
                                    .font(.avenirCaption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "calendar")
                                .foregroundColor(.dashboardGold)
                        }
                    }
                }
            }
            .navigationTitle("Snooze Follow-up")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                        .controlSize(.regular)
                }
            }
            .onAppear {
                let d = defaultLaterTodayDate
                let calendar = Calendar.current
                let hour24 = calendar.component(.hour, from: d)
                laterTodayAmPm = hour24 >= 12 ? 1 : 0
                let h12 = hour24 % 12  // 0...11 where 0 = 12 o'clock
                // laterTodayHour = (index % 12) + 1, so to get hour h12 we need index % 12 == h12 - 1
                // Special case: h12==0 means 12 o'clock, which needs index % 12 == 11
                let hourStep = h12 == 0 ? 11 : h12 - 1
                laterTodayHourIndex = 720 - (720 % 12) + hourStep
                // Round to nearest 5min, then place in middle of the looping range
                let rawMinute = calendar.component(.minute, from: d)
                laterTodayMinuteIndex = 3600 - (3600 % 60) + rawMinute
            }
            .sheet(isPresented: $showingCustomPicker) {
                NavigationStack {
                    VStack {
                        DatePicker("Select Date",
                                   selection: $customDate,
                                   in: Date()...,
                                   displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .padding()

                        Text("Follow-up will be at 9:00 AM")
                            .font(.avenirCaption)
                            .foregroundColor(.secondary)
                            .padding(.bottom)
                    }
                    .navigationTitle("Choose Date")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Cancel") { showingCustomPicker = false }
                                .font(.avenirBody)
                                .buttonStyle(.borderedProminent)
                                .buttonBorderShape(.capsule)
                                .tint(.scriptBlue)
                                .controlSize(.regular)
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") {
                                let calendar = Calendar.current
                                var components = calendar.dateComponents([.year, .month, .day], from: customDate)
                                components.hour = 9
                                components.minute = 0
                                components.second = 0
                                if let finalDate = calendar.date(from: components) {
                                    let startOfToday = calendar.startOfDay(for: Date())
                                    let startOfNewDate = calendar.startOfDay(for: finalDate)
                                    let dayComponents = calendar.dateComponents([.day], from: startOfToday, to: startOfNewDate)
                                    let days = max(1, dayComponents.day ?? 1)
                                    onSnooze(finalDate, days, false)
                                }
                                dismiss()
                                showingCustomPicker = false
                            }
                            .font(.avenirBody).bold()
                            .buttonStyle(.borderedProminent)
                            .buttonBorderShape(.capsule)
                            .tint(.recipientGreen)
                            .controlSize(.regular)
                        }
                    }
                }
            }
            .confirmationDialog(
                "Archive Submission",
                isPresented: $showingArchiveConfirmation,
                titleVisibility: .visible
            ) {
                Button("Archive", role: .destructive) {
                    onSnooze(Date.distantFuture, 0, true)
                    dismiss()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This submission will be moved to the archive and removed from your active dashboard.")
            }
        }
    }
}
