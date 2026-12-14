import SwiftUI
import UIKit

@main
struct PrachiPatiApp: App {
    @State private var garden = GardenModel()
    @State private var plan = StudyPlan()

    init() {
        // Keep photos around so the grids don't re-download them.
        URLCache.shared = URLCache(memoryCapacity: 64 * 1024 * 1024, diskCapacity: 512 * 1024 * 1024)

        let tabBar = UITabBarAppearance()
        tabBar.configureWithDefaultBackground()
        tabBar.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        tabBar.backgroundColor = UIColor(red: 0.08, green: 0.01, blue: 0.04, alpha: 0.35)
        UITabBar.appearance().standardAppearance = tabBar
        UITabBar.appearance().scrollEdgeAppearance = tabBar
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(garden)
                .environment(plan)
                .preferredColorScheme(.dark)
                .tint(Theme.rose)
        }
    }
}

enum AppTab: Hashable { case home, garden, stats, gallery, more }

struct RootView: View {
    @Environment(GardenModel.self) private var garden
    @Environment(StudyPlan.self) private var plan
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab: AppTab = .home

    var body: some View {
        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)
            GardenView()
                .tabItem { Label("Garden", systemImage: "leaf") }
                .tag(AppTab.garden)
            StatsView()
                .tabItem { Label("Stats", systemImage: "chart.bar.xaxis") }
                .tag(AppTab.stats)
            GalleryView()
                .tabItem { Label("Gallery", systemImage: "photo.on.rectangle") }
                .tag(AppTab.gallery)
            MoreView()
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
                .tag(AppTab.more)
        }
        .onAppear {
            Notifications.requestAuthorizationIfNeeded()
            // Reopen straight into a session that was still growing.
            if garden.phase == .growing { tab = .garden }
        }
        .onChange(of: tab) { _, _ in Haptics.tick() }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                garden.didEnterBackground()
                // A reminder every 8 hours she stays away (cleared when she's back).
                Notifications.scheduleNudges(forest: garden.forest, plan: plan)
            case .active:
                garden.didBecomeActive()
                Notifications.cancelNudges()
                // After unlocking, always land back on the growing tree.
                if garden.phase == .growing { tab = .garden }
            default: break
            }
        }
    }
}
