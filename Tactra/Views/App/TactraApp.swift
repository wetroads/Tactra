// Tactra/Views/App/TactraApp.swift — 11 Apr 2026 a36
import SwiftUI
import SwiftData
import CoreData
import StoreKit
import UserNotifications
import WidgetKit
import Combine

// MARK: - CloudSyncMonitor

@MainActor
final class CloudSyncMonitor: ObservableObject {
    static let shared = CloudSyncMonitor()
    @Published var refreshTrigger = UUID()
 
    private init() {
        NotificationCenter.default.addObserver(
            forName: .NSPersistentStoreRemoteChange,
            object: nil,
            queue: nil
        ) { _ in
            Task { @MainActor in
                #if DEBUG
                print("☁️ NSPersistentStoreRemoteChange — triggering UI refresh")
                #endif
                CloudSyncMonitor.shared.refreshTrigger = UUID()
            }
        }
    }
}

// MARK: - App

@main
struct ScriptTrackerApp: App {

    let container: ModelContainer

    init() {
        print("☁️ CloudKit container: iCloud.com.jbhentertainment.Tactra")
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
            print("📦 iOS store URL: \(container.configurations.first?.url.path ?? "unknown")")
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }

    @State private var isLoaded = false
    @StateObject private var notificationManager = NotificationManager.shared
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if isLoaded {
                    AdaptiveContentView()
                        .transition(.opacity)
                        .tint(Color(.label))
                        .environmentObject(notificationManager)
                        .environmentObject(subscriptionManager)
                } else {
                    SplashScreenView()
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                withAnimation(.easeInOut(duration: 0.5)) {
                                    isLoaded = true
                                }
                            }
                        }
                }
            }
            .preferredColorScheme(.dark)
            .task {
                await subscriptionManager.listenForTransactions()
            }
            .onChange(of: isLoaded) { _, loaded in
                guard loaded else { return }
                // Replay pending notification navigation
                if let stableID = notificationManager.pendingSubmissionID {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        NotificationCenter.default.post(
                            name: .navigateToSubmission,
                            object: nil,
                            userInfo: ["stableID": stableID]
                        )
                    }
                }
                // Replay pending widget deep-link
                if let tier = notificationManager.pendingWidgetTier {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        NotificationCenter.default.post(
                            name: .widgetDeepLink,
                            object: nil,
                            userInfo: ["tier": tier]
                        )
                        notificationManager.pendingWidgetTier = nil
                    }
                }
            }
            .onOpenURL { url in
                guard url.scheme == "tactra" else { return }
                if url.host == "submission",
                   let uuidString = url.pathComponents.dropFirst().first,
                   let uuid = UUID(uuidString: uuidString) {
                    NotificationCenter.default.post(
                        name: .navigateToSubmission,
                        object: nil,
                        userInfo: ["stableID": uuid]
                    )
                } else if url.host == "time",
                          let tier = url.pathComponents.last {
                    print("🎯 onOpenURL time tier: \(tier)")
                    if isLoaded {
                        // App already loaded — post immediately
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            NotificationCenter.default.post(
                                name: .widgetDeepLink,
                                object: nil,
                                userInfo: ["tier": tier]
                            )
                        }
                    } else {
                        // Cold start — store and replay once splash clears
                        notificationManager.pendingWidgetTier = tier
                    }
                }
            }
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                NSUbiquitousKeyValueStore.default.synchronize()
                CustomStatusManager.shared.load()
                Task { await subscriptionManager.refreshTier() }
            }
        }
    }
}

// MARK: - Adaptive routing

struct AdaptiveContentView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                iPadContentView()
            } else {
                ContentView()
            }
        }
    }
}
