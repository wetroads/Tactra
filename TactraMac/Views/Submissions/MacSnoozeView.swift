// TactraMac/Views/Submissions/MacSnoozeView.swift — 10 Apr 2026 mac a10
import SwiftUI
import SwiftData
import WidgetKit

struct MacSnoozeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let submission: Submission
    let onSnooze: (Date, Int, Bool) -> Void

    // Later Today — adjustable time, default +3hrs
    @State private var laterTime: Date = Date().addingTimeInterval(3 * 3600)
    @State private var laterHour: Int = {
        let h = Calendar.current.component(.hour, from: Date().addingTimeInterval(3 * 3600))
        return h
    }()
    @State private var laterMinute: Int = {
        let m = Calendar.current.component(.minute, from: Date().addingTimeInterval(3 * 3600))
        return m
    }()

    private var computedLaterTime: Date {
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day], from: Date())
        comps.hour = laterHour
        comps.minute = laterMinute
        comps.second = 0
        let result = cal.date(from: comps) ?? Date()
        return result > Date() ? result : result.addingTimeInterval(86400)
    }

    private func formattedTime(_ hour: Int, _ minute: Int) -> String {
        let ampm = hour >= 12 ? "PM" : "AM"
        let h = hour % 12 == 0 ? 12 : hour % 12
        return String(format: "%d:%02d %@", h, minute, ampm)
    }
    @State private var showingCustomPicker = false
    @State private var customDate: Date = {
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day],
            from: cal.date(byAdding: .day, value: 7, to: Date()) ?? Date())
        comps.hour = 9; comps.minute = 0; comps.second = 0
        return cal.date(from: comps) ?? Date()
    }()
    @State private var showingArchiveConfirm = false

    private var tomorrow9am: Date {
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day],
            from: cal.date(byAdding: .day, value: 1, to: Date()) ?? Date())
        comps.hour = 9; comps.minute = 0; comps.second = 0
        return cal.date(from: comps) ?? Date()
    }

    private var nextMonday9am: Date {
        let cal = Calendar.current
        let today = Date()
        let weekday = cal.component(.weekday, from: today) // 1=Sun 2=Mon...
        let daysUntilMonday = weekday == 2 ? 7 : (9 - weekday) % 7 == 0 ? 7 : (9 - weekday) % 7
        let monday = cal.date(byAdding: .day, value: daysUntilMonday, to: today) ?? today
        var comps = cal.dateComponents([.year, .month, .day], from: monday)
        comps.hour = 9; comps.minute = 0; comps.second = 0
        return cal.date(from: comps) ?? monday
    }

    private func reloadWidget() {
        let snapshots = (try? modelContext.fetch(FetchDescriptor<Submission>(predicate: #Predicate { $0.isArchived != true }))) ?? []
        WidgetDataProvider.writeSnapshot(from: snapshots)
        WidgetCenter.shared.reloadAllTimelines()
        #if DEBUG
        print("🔄 WidgetCenter.reloadAllTimelines() called from MacSnoozeView")
        #endif
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }
                    .font(.avenirBody).foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                    .buttonStyle(.plain)
                Spacer()
                Text("Snooze Follow-up")
                    .font(.avenirHeadline).foregroundColor(.primary)
                Spacer()
                Button("Cancel") { dismiss() }.font(.avenirBody)
                    .opacity(0).disabled(true)
                    .padding(.horizontal, 16).padding(.vertical, 8)
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    MacFormSection(title: "Options") {

                        // Later Today — with inline time picker
                        VStack(spacing: 0) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Later Today")
                                        .font(.avenirBody).foregroundColor(.primary)
                                    Text("Adjust time below")
                                        .font(.avenirCaption).foregroundColor(.secondary)
                                }
                                Spacer()
                                HStack(spacing: 4) {
                                    // Hour stepper
                                    VStack(spacing: 2) {
                                        Button { laterHour = (laterHour + 1) % 24 } label: {
                                            Image(systemName: "chevron.up")
                                                .font(.system(size: 16))
                                                .foregroundColor(.secondary)
                                                .frame(width: 36, height: 28)
                                                .contentShape(Rectangle())
                                        }.buttonStyle(.plain)
                                        Text(laterHour % 12 == 0 ? "12" : "\(laterHour % 12)")
                                            .font(.avenirTitle2).foregroundColor(.dashboardGold)
                                            .frame(width: 36)
                                        Button { laterHour = (laterHour - 1 + 24) % 24 } label: {
                                            Image(systemName: "chevron.down")
                                                .font(.system(size: 16))
                                                .foregroundColor(.secondary)
                                                .frame(width: 36, height: 28)
                                                .contentShape(Rectangle())
                                        }.buttonStyle(.plain)
                                    }
                                    Text(":").font(.avenirTitle2).foregroundColor(.dashboardGold)
                                    // Minute stepper (1min steps)
                                    VStack(spacing: 2) {
                                        Button { laterMinute = (laterMinute + 1) % 60 } label: {
                                            Image(systemName: "chevron.up")
                                                .font(.system(size: 16))
                                                .foregroundColor(.secondary)
                                                .frame(width: 36, height: 28)
                                                .contentShape(Rectangle())
                                        }.buttonStyle(.plain)
                                        Text(String(format: "%02d", laterMinute))
                                            .font(.avenirTitle2).foregroundColor(.dashboardGold)
                                            .frame(width: 36)
                                        Button { laterMinute = (laterMinute - 1 + 60) % 60 } label: {
                                            Image(systemName: "chevron.down")
                                                .font(.system(size: 16))
                                                .foregroundColor(.secondary)
                                                .frame(width: 36, height: 28)
                                                .contentShape(Rectangle())
                                        }.buttonStyle(.plain)
                                    }
                                    // AM/PM
                                    VStack(spacing: 2) {
                                        Button { laterHour = (laterHour + 12) % 24 } label: {
                                            Image(systemName: "chevron.up")
                                                .font(.system(size: 16))
                                                .foregroundColor(.secondary)
                                                .frame(width: 36, height: 28)
                                                .contentShape(Rectangle())
                                        }.buttonStyle(.plain)
                                        Text(laterHour >= 12 ? "PM" : "AM")
                                            .font(.avenirBody).foregroundColor(.dashboardGold)
                                            .frame(width: 36)
                                        Button { laterHour = (laterHour + 12) % 24 } label: {
                                            Image(systemName: "chevron.down")
                                                .font(.system(size: 16))
                                                .foregroundColor(.secondary)
                                                .frame(width: 36, height: 28)
                                                .contentShape(Rectangle())
                                        }.buttonStyle(.plain)
                                    }
                                }
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12)
                            HStack {
                                Spacer()
                                Button {
                                    dismiss()
                                    onSnooze(computedLaterTime, 0, false)
                                    reloadWidget()
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "clock.arrow.circlepath")
                                        Text("Snooze to \(formattedTime(laterHour, laterMinute))")
                                    }
                                    .font(.avenirBody).bold().foregroundColor(.black)
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.dashboardGold))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16).padding(.bottom, 12)
                        }

                        Divider().padding(.leading, 16)

                        // Tomorrow 9am
                        Button {
                            let d = tomorrow9am
                            dismiss()
                            onSnooze(d, 1, false)
                            reloadWidget()
                        } label: {
                            MacFormRow(label: "Tomorrow") {
                                HStack(spacing: 6) {
                                    Text(tomorrow9am.formatted(date: .abbreviated, time: .omitted) + " · 9:00 AM")
                                        .font(.avenirBody).foregroundColor(.orange)
                                    Image(systemName: "chevron.right")
                                        .font(.caption).foregroundColor(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Divider().padding(.leading, 16)

                        // Next Week — Monday 9am
                        Button {
                            let d = nextMonday9am
                            let days = Calendar.current.dateComponents([.day],
                                from: Calendar.current.startOfDay(for: Date()),
                                to: Calendar.current.startOfDay(for: d)).day ?? 7
                            dismiss()
                            onSnooze(d, days, false)
                            reloadWidget()
                        } label: {
                            MacFormRow(label: "Next Week") {
                                HStack(spacing: 6) {
                                    Text(nextMonday9am.formatted(date: .abbreviated, time: .omitted) + " · 9:00 AM")
                                        .font(.avenirBody).foregroundColor(.purple)
                                    Image(systemName: "chevron.right")
                                        .font(.caption).foregroundColor(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Divider().padding(.leading, 16)

                        // Custom Date
                        Button { showingCustomPicker.toggle() } label: {
                            MacFormRow(label: "Custom Date") {
                                HStack(spacing: 6) {
                                    Text(customDate.formatted(date: .abbreviated, time: .omitted))
                                        .font(.avenirBody).foregroundColor(.scriptBlue)
                                    Image(systemName: showingCustomPicker ? "chevron.up" : "chevron.right")
                                        .font(.caption).foregroundColor(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showingCustomPicker, arrowEdge: .trailing) {
                            VStack(spacing: 12) {
                                DatePicker("", selection: $customDate, in: Date()..., displayedComponents: .date)
                                    .datePickerStyle(.graphical)
                                    .labelsHidden()
                                    .tint(.dashboardGold)
                                Button("Set Date · 9:00 AM") {
                                    let cal = Calendar.current
                                    var comps = cal.dateComponents([.year, .month, .day], from: customDate)
                                    comps.hour = 9; comps.minute = 0; comps.second = 0
                                    if let finalDate = cal.date(from: comps) {
                                        let days = cal.dateComponents([.day],
                                            from: cal.startOfDay(for: Date()),
                                            to: cal.startOfDay(for: finalDate)).day ?? 1
                                        dismiss()
                                        onSnooze(finalDate, max(1, days), false)
                                        reloadWidget()
                                    }
                                }
                                .font(.avenirBody).bold().foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.dashboardGold))
                                .buttonStyle(.plain)
                                .padding(.horizontal, 12).padding(.bottom, 12)
                            }
                            .frame(width: 320)
                        }
                    }

                    MacFormSection(title: "Archive") {
                        Button { showingArchiveConfirm = true } label: {
                            MacFormRow(label: "Archive Submission") {
                                Image(systemName: "archivebox").foregroundColor(.orange)
                            }
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(24)
            }
        }
        .frame(minWidth: 400, minHeight: 600)
        .frame(maxHeight: .infinity)
        .sheet(isPresented: $showingArchiveConfirm) {
            MacConfirmSheet(
                title: "Archive Submission",
                message: "Move \(submission.script?.title ?? "this submission") to the archive?",
                confirmLabel: "Archive",
                confirmColor: .orange,
                icon: "archivebox"
            ) {
                dismiss()
                onSnooze(Date.distantFuture, 0, true)
                reloadWidget()
            }
        }
    }
}
