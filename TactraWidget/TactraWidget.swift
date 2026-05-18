// TactraWidget/TactraWidget.swift — 24 Apr 2026 a20
import WidgetKit
import SwiftUI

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
        case .overdue:  return Color(red: 0.94, green: 0.04, blue: 0.04) // Ferrari red
        case .today:    return Color(red: 1.0, green: 0.75, blue: 0.0)   // Gold
        case .tomorrow: return Color(red: 0.85, green: 0.55, blue: 0.0) // Darker amber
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
        let cal = Calendar.current
        let now = Date()
        let today = cal.startOfDay(for: now)
        let tomorrow = cal.date(byAdding: .day, value: 1, to: today) ?? now
        let nextWeekEnd = cal.date(byAdding: .day, value: 8, to: today) ?? now // tomorrow + 7 days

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
        let counts = TierCounts(overdue: overdueCount, today: todayCount, tomorrow: tomorrowCount, nextWeek: nextWeekCount)
        return SlateWidgetEntry(date: now, counts: counts)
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
    var deepLinkURL: URL {
        switch self {
        case .overdue:  return URL(string: "tactra://time/overdue")!
        case .today:    return URL(string: "tactra://time/today")!
        case .tomorrow: return URL(string: "tactra://time/tomorrow")!
        case .nextWeek: return URL(string: "tactra://time/thisweek")!
        }
    }
}

// MARK: - Small Widget — most urgent count only

struct SmallWidgetView: View {
    let entry: SlateWidgetEntry

    var body: some View {
        ZStack {
            if entry.counts.isEmpty {
                allClearView
            } else if let tier = entry.counts.mostUrgentTier {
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
        }
        .widgetURL(entry.counts.mostUrgentTier?.deepLinkURL ?? URL(string: "tactra://time/overdue")!)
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

// MARK: - Medium Widget — 4 vertical tiles side by side

struct MediumWidgetView: View {
    let entry: SlateWidgetEntry

    var body: some View {
        ZStack {
            VStack(spacing: 4) {
                // Header
                #if os(iOS)
                Text("Tactra")
                    .font(.custom("Avenir-Light", size: 13))
                    .foregroundColor(goldColor)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 2)
                #else
                Text("Tactra")
                    .font(.custom("Avenir-Light", size: 13))
                    .foregroundColor(goldColor)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 2)
                #endif

                // 4 tiles side by side — each tappable
                HStack(spacing: 6) {
                    Link(destination: UrgencyTier.overdue.deepLinkURL) {
                        SummaryTile(tier: .overdue,  count: entry.counts.overdue)
                    }
                    Link(destination: UrgencyTier.today.deepLinkURL) {
                        SummaryTile(tier: .today,    count: entry.counts.today)
                    }
                    Link(destination: UrgencyTier.tomorrow.deepLinkURL) {
                        SummaryTile(tier: .tomorrow, count: entry.counts.tomorrow)
                    }
                    Link(destination: UrgencyTier.nextWeek.deepLinkURL) {
                        SummaryTile(tier: .nextWeek, count: entry.counts.nextWeek)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
            }
        }
    }
}

// MARK: - Lock Screen Widget

struct LockScreenWidgetView: View {
    let entry: SlateWidgetEntry

    var body: some View {
        if entry.counts.isEmpty {
            ZStack {
                Circle().strokeBorder(lineWidth: 2)
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 20, weight: .medium))
            }
        } else {
            let tier = entry.counts.mostUrgentTier!
            let count = entry.counts.mostUrgentCount
            ZStack {
                Circle().strokeBorder(lineWidth: 2)
                VStack(spacing: 1) {
                    Text("\(count)")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                    Text(tier.label)
                        .font(.system(size: 7, weight: .medium))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
                .padding(6)
            }
        }
    }
}

// MARK: - Entry View router

struct TactraWidgetEntryView: View {
    var entry: SlateWidgetEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:
            SmallWidgetView(entry: entry)
        case .systemMedium:
            MediumWidgetView(entry: entry)
        #if os(iOS)
        case .accessoryCircular:
            LockScreenWidgetView(entry: entry)
        #endif
        default:
            SmallWidgetView(entry: entry)
        }
    }
}

// MARK: - Widget Configuration

struct TactraWidget: Widget {
    let kind: String = "TactraWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SlateWidgetProvider()) { entry in
            TactraWidgetEntryView(entry: entry)
                .containerBackground(darkBG, for: .widget)
        }
        #if os(iOS)
        .configurationDisplayName("Tactra")
        #else
        .configurationDisplayName("Tactra")
        #endif
        .description("Track your script submission follow-ups.")
        #if os(iOS)
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular])
        #else
        .supportedFamilies([.systemSmall, .systemMedium])
        #endif
    }
}

// MARK: - Previews

#Preview("Small", as: .systemSmall) {
    TactraWidget()
} timeline: {
    SlateWidgetEntry(date: .now, counts: TierCounts(overdue: 1, today: 2, tomorrow: 2, nextWeek: 6))
}

#Preview("Medium", as: .systemMedium) {
    TactraWidget()
} timeline: {
    SlateWidgetEntry(date: .now, counts: TierCounts(overdue: 1, today: 2, tomorrow: 2, nextWeek: 6))
}
