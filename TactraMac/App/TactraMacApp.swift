// TactraMac/App/TactraMacApp.swift — 17 Apr 2026 mac a46
#if os(macOS)
import SwiftUI
import SwiftData
import UserNotifications
import Carbon
import Combine

enum WidgetDestination: String, Codable, Equatable {
    case overdue
    case today
    case tomorrow
    case thisWeek

    init?(tier: String) {
        switch tier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "overdue":
            self = .overdue
        case "today":
            self = .today
        case "tomorrow":
            self = .tomorrow
        case "thisweek", "next7days", "nextweek":
            self = .thisWeek
        default:
            return nil
        }
    }

    init?(url: URL) {
        guard (url.scheme == "tactramac" || url.scheme == "tactra"),
              url.host == "time",
              let tier = url.pathComponents.last else { return nil }
        self.init(tier: tier)
    }
}
#endif

enum PendingWidgetDestinationStore {
    static let appGroupID = "group.com.jbhentertainment.Tactra"
    static let fileName = "pendingWidgetDestination"
    static let legacyFileName = "pendingWidgetTier"
    static let userDefaultsKey = "pendingWidgetDestination"
    static let legacyUserDefaultsKey = "pendingWidgetTier"

    private static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent(fileName)
    }

    private static var legacyFileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent(legacyFileName)
    }

    static func set(_ destination: WidgetDestination) {
        UserDefaults.standard.set(destination.rawValue, forKey: userDefaultsKey)
        UserDefaults.standard.removeObject(forKey: legacyUserDefaultsKey)

        guard let url = fileURL else { return }
        try? destination.rawValue.write(to: url, atomically: true, encoding: .utf8)
        if let legacyURL = legacyFileURL {
            try? FileManager.default.removeItem(at: legacyURL)
        }
    }

    static func peek() -> WidgetDestination? {
        if let url = fileURL,
           let rawValue = try? String(contentsOf: url, encoding: .utf8),
           let destination = WidgetDestination(tier: rawValue) {
            return destination
        }

        if let rawValue = UserDefaults.standard.string(forKey: userDefaultsKey),
           let destination = WidgetDestination(tier: rawValue) {
            return destination
        }

        if let legacyURL = legacyFileURL,
           let rawValue = try? String(contentsOf: legacyURL, encoding: .utf8),
           let destination = WidgetDestination(tier: rawValue) {
            return destination
        }

        if let rawValue = UserDefaults.standard.string(forKey: legacyUserDefaultsKey),
           let destination = WidgetDestination(tier: rawValue) {
            return destination
        }

        return nil
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
        UserDefaults.standard.removeObject(forKey: legacyUserDefaultsKey)
        if let url = fileURL {
            try? FileManager.default.removeItem(at: url)
        }
        if let legacyURL = legacyFileURL {
            try? FileManager.default.removeItem(at: legacyURL)
        }
    }
}

@MainActor
final class AppRouter: ObservableObject {
    static let shared = AppRouter()

    @Published private(set) var pendingWidgetDestination: WidgetDestination?

    private init() {
        pendingWidgetDestination = PendingWidgetDestinationStore.peek()
    }

    func receiveWidgetDestination(_ destination: WidgetDestination) {
        PendingWidgetDestinationStore.set(destination)
        pendingWidgetDestination = destination
    }

    func hydratePendingWidgetDestination() {
        if pendingWidgetDestination == nil {
            pendingWidgetDestination = PendingWidgetDestinationStore.peek()
        }
    }

    func markWidgetDestinationHandled() {
        pendingWidgetDestination = nil
        PendingWidgetDestinationStore.clear()
    }
}

// MARK: - AppDelegate for URL handling

class MacAppDelegate: NSObject, NSApplicationDelegate {

    private var windowObserver: NSObjectProtocol?

    private func activateApp() {
        NSApp.setActivationPolicy(.regular)
        NSApp.unhide(nil)
        NSApp.activate()
    }

    private func surfaceWindow(_ window: NSWindow) {
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    private func foregroundMainWindow() {
        DispatchQueue.main.async {
            self.activateApp()

            if let window = NSApp.windows.first(where: { $0.canBecomeKey }) ?? NSApp.windows.first {
                // Window already exists — surface it immediately.
                self.surfaceWindow(window)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    self.activateApp()
                    self.surfaceWindow(window)
                }
            } else {
                // Cold start: window not created yet. Observe for it.
                self.waitForWindowThenForeground()
            }
        }
    }

    private func waitForWindowThenForeground() {
        // Remove any existing observer to avoid stacking.
        if let existing = windowObserver {
            NotificationCenter.default.removeObserver(existing)
            windowObserver = nil
        }

        windowObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didBecomeKeyNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self, let window = notification.object as? NSWindow else { return }
            // Clean up observer before acting.
            if let obs = self.windowObserver {
                NotificationCenter.default.removeObserver(obs)
                self.windowObserver = nil
            }
            self.activateApp()
            self.surfaceWindow(window)
        }
    }

    func bringAppToFront() {
        foregroundMainWindow()
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleURL(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
        print("🔧 MacAppDelegate: Apple Event handler registered")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleURL(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
        print("🔧 MacAppDelegate: Apple Event handler re-registered after launch")
        // Ensure window is visible — covers cold start from widget/URL launch
        foregroundMainWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            foregroundMainWindow()
        }
        return true
    }

    @objc func handleURL(_ event: NSAppleEventDescriptor, withReplyEvent: NSAppleEventDescriptor) {
        guard let urlString = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue,
              let url = URL(string: urlString) else { return }
        print("🌐 MacAppDelegate handleURL: \(url)")
        guard let destination = WidgetDestination(url: url) else { return }
        print("🎯 MacAppDelegate time destination: \(destination.rawValue)")
        DispatchQueue.main.async {
            AppRouter.shared.receiveWidgetDestination(destination)
            self.foregroundMainWindow()
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            print("🌐 MacAppDelegate open url: \(url)")
            guard let destination = WidgetDestination(url: url) else { continue }
            print("🎯 MacAppDelegate time destination: \(destination.rawValue)")
            DispatchQueue.main.async {
                AppRouter.shared.receiveWidgetDestination(destination)
                self.foregroundMainWindow()
            }
        }
    }
}

// MARK: - App

@main
struct TactraMacApp: App {

    @NSApplicationDelegateAdaptor(MacAppDelegate.self) var appDelegate

    let container: ModelContainer
    @StateObject private var notificationManager = NotificationManager.shared
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @StateObject private var appRouter = AppRouter.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        do {
            let schema = Schema([
                Script.self,
                Recipient.self,
                Submission.self,
                SubmissionNote.self,
                StatusHistory.self,
                CallRecord.self
            ])
            let config = ModelConfiguration(
                schema: schema,
                cloudKitDatabase: .private("iCloud.com.jbhentertainment.Tactra")
            )
            container = try ModelContainer(for: schema, configurations: [config])
            container.mainContext.autosaveEnabled = true
            print("📦 Mac store URL: \(container.configurations.first?.url.path ?? "unknown")")
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }

        #if DEBUG
        DispatchQueue.main.async {
            SubscriptionManager.shared.currentTier = .allPlatforms
        }
        #endif

        // Observe iCloud KV store changes (custom statuses)
        NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: NSUbiquitousKeyValueStore.default,
            queue: .main
        ) { _ in
            #if DEBUG
            print("☁️ KVStore changed externally — posting kvStoreDidChange")
            #endif
            NotificationCenter.default.post(name: .kvStoreDidChange, object: nil)
        }

        NSUbiquitousKeyValueStore.default.synchronize()

        // Request notification permission and set delegate
        UNUserNotificationCenter.current().delegate = NotificationManager.shared
        NotificationManager.shared.requestAuthorization()
    }

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .environmentObject(notificationManager)
                .environmentObject(subscriptionManager)
                .environmentObject(appRouter)
                .preferredColorScheme(.dark)
                .task {
                    await subscriptionManager.listenForTransactions()
                }
                .onOpenURL { url in
                    guard let destination = WidgetDestination(url: url) else { return }
                    print("🎯 onOpenURL destination: \(destination.rawValue)")
                    appRouter.receiveWidgetDestination(destination)
                    appDelegate.bringAppToFront()
                }
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                NSUbiquitousKeyValueStore.default.synchronize()
                CustomStatusManager.shared.load()
                #if !DEBUG
                Task { await subscriptionManager.refreshTier() }
                #endif
            }
        }
        .handlesExternalEvents(matching: Set(["*"]))
        #if os(macOS)
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1100, height: 700)
        #endif
    }
}
