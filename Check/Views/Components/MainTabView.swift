import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var storeKitService: StoreKitService
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            CheckInView(switchToCalendar: { selectedTab = 1 })
                .tabItem {
                    Label("Check In", systemImage: "plus.circle.fill")
                }
                .tag(0)

            CalendarScreenView()
                .tabItem {
                    Label("Calendar", systemImage: "calendar")
                }
                .tag(1)

            InsightsView()
                .tabItem {
                    Label("Insights", systemImage: storeKitService.isPremium ? "chart.bar.fill" : "lock.fill")
                }
                .tag(2)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(3)
        }
        .tint(.sage)
    }
}
