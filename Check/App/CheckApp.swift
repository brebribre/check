import SwiftUI

@main
struct CheckApp: App {
    let persistenceController = PersistenceController.shared
    @StateObject private var storeKitService = StoreKitService()
    @AppStorage("onboardingComplete") private var onboardingComplete = false

    var body: some Scene {
        WindowGroup {
            if onboardingComplete {
                MainTabView()
                    .environment(\.managedObjectContext, persistenceController.container.viewContext)
                    .environmentObject(storeKitService)
            } else {
                OnboardingView()
                    .environment(\.managedObjectContext, persistenceController.container.viewContext)
                    .environmentObject(storeKitService)
            }
        }
    }
}
