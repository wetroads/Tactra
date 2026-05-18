// TactraMacWidget/TactraMacWidget.swift — 13 Apr 2026 mac a14
import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Shared model

struct WidgetSubmissionEntry: Identifiable {
    let id: UUID
    let scriptTitle: String
    let recipientName: String
    let followUpDate: Date
    let status: String
}

enum UrgencyTier: Int, Codable, Comparable {
    case overdue = 0
    case today = 1
    case tomorrow = 2
    case nextWeek = 3

    static func < (lhs: UrgencyTier, rhs: UrgencyTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var label: String {
        switch self {
        case .overdue:  return "Overdue"
        case .today:    return "Today"
        case .tomorrow: return "Tomorrow"
        case .nextWeek: return "Next 7 Days"
        }
    }

    var tileColor: Color {
        switch self {
        case .overdue:  return Color(red: 0.94, green: 0.04, blue: 0.04)
        case .today:    return Color(red: 1.0, green: 0.75, blue: 0.0)
        case .tomorrow: return Color(red: 0.85, green: 0.55, blue: 0.0)
        case .nextWeek: return Color(red: 0.2, green: 0.65, blue: 0.35)
        }
    }

    var textColor: Color {
        switch self {
        case .today, .tomorrow: return .black
        default: return .white
        }
    }

    var dimmedColor: Color {
        switch self {
        case .overdue:  return Color(red: 0.94, green: 0.04, blue: 0.04).opacity(0.25)
        case .today:    return Color(red: 1.0, green: 0.75, blue: 0.0).opacity(0.25)
        case .tomorrow: return Color(red: 0.85, green: 0.55, blue: 0.0).opacity(0.25)
        case .nextWeek: return Color(red: 0.2, green: 0.65, blue: 0.35).opacity(0.25)
        }
    }
}

// MARK: - Snapshot reader

private struct SnapshotReader {
    static let appGroupID = "group.com.jbhentertainment.Tactra"
    static let snapshotFileName = "widget_snapshot.json"

    static func read() -> [WidgetSubmissionEntry] {
        guard let url = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent(snapshotFileName) else { return [] }
        do {
            let data = try Data(contentsOf: url)
            guard let array = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
            return array.compactMap { dict in
                guard
                    let idString = dict["id"] as? String,
                    let id = UUID(uuidString: idString),
                    let scriptTitle = dict["scriptTitle"] as? String,
                    let recipientName = dict["recipientName"] as? String,
                    let followUpTimestamp = dict["followUpDate"] as? Double,
                    let status = dict["status"] as? String
                else { return nil }
                let followUpDate = Date(timeIntervalSince1970: followUpTimestamp)
                return WidgetSubmissionEntry(
                    id: id,
                    scriptTitle: scriptTitle,
                    recipientName: recipientName,
                    followUpDate: followUpDate,
                    status: status
                )
            }
        } catch {
            return []
        }
    }
}

// MARK: - Counts model

struct TierCounts {
    let overdue: Int
    let today: Int
    let tomorrow: Int
    let nextWeek: Int

    var mostUrgentTier: UrgencyTier? {
        if overdue > 0 { return .overdue }
        if today > 0 { return .today }
        if tomorrow > 0 { return .tomorrow }
        if nextWeek > 0 { return .nextWeek }
        return nil
    }

    var mostUrgentCount: Int {
        switch mostUrgentTier {
        case .overdue:  return overdue
        case .today:    return today
        case .tomorrow: return tomorrow
        case .nextWeek: return nextWeek
        case nil:       return 0
        }
    }

    var isEmpty: Bool { overdue == 0 && today == 0 && tomorrow == 0 && nextWeek == 0 }
}

// MARK: - Timeline Entry

struct SlateWidgetEntry: TimelineEntry {
    let date: Date
    let counts: TierCounts
}

// MARK: - Provider

struct SlateWidgetProvider: TimelineProvider {

    func placeholder(in context: Context) -> SlateWidgetEntry {
        SlateWidgetEntry(date: Date(), counts: TierCounts(overdue: 1, today: 2, tomorrow: 2, nextWeek: 6))
    }

    func getSnapshot(in context: Context, completion: @escaping (SlateWidgetEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SlateWidgetEntry>) -> Void) {
        let entry = makeEntry()
        let nextMidnight = Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: 1, to: Date())!)
        let fourHours = Date().addingTimeInterval(4 * 60 * 60)
        let nextRefresh = min(nextMidnight, fourHours)
        let timeline = Timeline(entries: [entry], policy: .after(nextRefresh))
        completion(timeline)
    }

    private func makeEntry() -> SlateWidgetEntry {
        let all = SnapshotReader.read()
        var cal = Calendar.current
        cal.timeZone = TimeZone.current
        let now = Date()
        let today = cal.startOfDay(for: now)
        let tomorrow = cal.date(byAdding: .day, value: 1, to: today) ?? now
        let nextWeekEnd = cal.date(byAdding: .day, value: 8, to: today) ?? now

        var overdueCount = 0, todayCount = 0, tomorrowCount = 0, nextWeekCount = 0
        for entry in all {
            let d = entry.followUpDate
            let start = cal.startOfDay(for: d)
            if d <= now {
                overdueCount += 1
            } else if cal.isDate(start, inSameDayAs: today) {
                todayCount += 1
            } else if cal.isDate(start, inSameDayAs: tomorrow) {
                tomorrowCount += 1
            } else if start < nextWeekEnd {
                nextWeekCount += 1
            }
        }
        return SlateWidgetEntry(date: now, counts: TierCounts(overdue: overdueCount, today: todayCount, tomorrow: tomorrowCount, nextWeek: nextWeekCount))
    }
}

// MARK: - Colours

private let darkBG    = Color(red: 0.1, green: 0.1, blue: 0.12)
private let goldColor = Color(red: 1.0, green: 0.75, blue: 0.0)

// MARK: - Summary Tile

struct SummaryTile: View {
    let tier: UrgencyTier
    let count: Int

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(count > 0 ? tier.tileColor : tier.dimmedColor)
            VStack(spacing: 2) {
                Text("\(count)")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(count > 0 ? tier.textColor : .white.opacity(0.3))
                Text(tier.label)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(count > 0 ? tier.textColor.opacity(0.8) : .white.opacity(0.2))
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 4)
        }
    }
}

// MARK: - Deep Link URL helper

extension UrgencyTier {
    var intentTier: String {
        switch self {
        case .overdue:  return "overdue"
        case .today:    return "today"
        case .tomorrow: return "tomorrow"
        case .nextWeek: return "thisweek"
        }
    }

    var deepLinkURL: URL {
        switch self {
        case .overdue:  return URL(string: "tactramac://time/overdue")!
        case .today:    return URL(string: "tactramac://time/today")!
        case .tomorrow: return URL(string: "tactramac://time/tomorrow")!
        case .nextWeek: return URL(string: "tactramac://time/thisweek")!
        }
    }
}

// MARK: - Small Widget

struct SmallWidgetView: View {
    let entry: SlateWidgetEntry

    var body: some View {
        if entry.counts.isEmpty {
            allClearView
        } else if let tier = entry.counts.mostUrgentTier {
            Button(intent: OpenTimePeriodIntent(tier: tier.intentTier)) {
                VStack(spacing: 6) {
                    Image(systemName: "envelope.badge.fill")
                        .font(.system(size: 20))
                        .foregroundColor(tier.tileColor)
                    Text("\(entry.counts.mostUrgentCount)")
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .foregroundColor(tier.tileColor)
                    Text(tier.label)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(tier.tileColor.opacity(0.8))
                }
            }
            .buttonStyle(.plain)
        } else {
            allClearView
        }
    }

    private var allClearView: some View {
        VStack(spacing: 6) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 28))
                .foregroundColor(goldColor)
            Text("All Clear")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(goldColor)
        }
    }
}

// MARK: - Medium Widget

struct MediumWidgetView: View {
    let entry: SlateWidgetEntry

    var body: some View {
        ZStack {
            VStack(spacing: 4) {
                Text("Tactra")
                    .font(.custom("Avenir-Light", size: 13))
                    .foregroundColor(goldColor)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 2)

                HStack(spacing: 6) {
                    Button(intent: OpenTimePeriodIntent(tier: UrgencyTier.overdue.intentTier)) {
                        SummaryTile(tier: .overdue, count: entry.counts.overdue)
                    }
                    .buttonStyle(.plain)
                    Button(intent: OpenTimePeriodIntent(tier: UrgencyTier.today.intentTier)) {
                        SummaryTile(tier: .today, count: entry.counts.today)
                    }
                    .buttonStyle(.plain)
                    Button(intent: OpenTimePeriodIntent(tier: UrgencyTier.tomorrow.intentTier)) {
                        SummaryTile(tier: .tomorrow, count: entry.counts.tomorrow)
                    }
                    .buttonStyle(.plain)
                    Button(intent: OpenTimePeriodIntent(tier: UrgencyTier.nextWeek.intentTier)) {
                        SummaryTile(tier: .nextWeek, count: entry.counts.nextWeek)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
            }
        }
    }
}

// MARK: - Entry View router

struct TactraMacWidgetEntryView: View {
    var entry: SlateWidgetEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:
            SmallWidgetView(entry: entry)
        case .systemMedium:
            MediumWidgetView(entry: entry)
        default:
            SmallWidgetView(entry: entry)
        }
    }
}

// MARK: - Widget Configuration

struct TactraMacWidget: Widget {
    let kind: String = "TactraMacWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SlateWidgetProvider()) { entry in
            TactraMacWidgetEntryView(entry: entry)
                .containerBackground(darkBG, for: .widget)
        }
        .configurationDisplayName("Tactra")
        .description("Track your script submission follow-ups.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Previews

#Preview("Small", as: .systemSmall) {
    TactraMacWidget()
} timeline: {
    SlateWidgetEntry(date: .now, counts: TierCounts(overdue: 1, today: 2, tomorrow: 2, nextWeek: 6))
}

#Preview("Medium", as: .systemMedium) {
    TactraMacWidget()
} timeline: {
    SlateWidgetEntry(date: .now, counts: TierCounts(overdue: 1, today: 2, tomorrow: 2, nextWeek: 6))
}
