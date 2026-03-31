import SwiftUI
import CoreData

struct SettingsView: View {
    @EnvironmentObject var storeKitService: StoreKitService
    @StateObject private var notificationService = NotificationService.shared

    @AppStorage("reminderEnabled") private var reminderEnabled = true
    @AppStorage("reminderHour") private var reminderHour = 21
    @AppStorage("reminderMinute") private var reminderMinute = 0

    @State private var reminderTime = Date()
    @State private var showPaywall = false
    @State private var showExportSuccess = false

    @Environment(\.managedObjectContext) private var viewContext

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground
                    .ignoresSafeArea()

                List {
                    // Reminder Section
                    Section {
                        Toggle("Daily Reminder", isOn: $reminderEnabled)
                            .tint(.sage)
                            .onChange(of: reminderEnabled) { newValue in
                                if newValue {
                                    Task {
                                        let granted = await notificationService.requestPermission()
                                        if granted {
                                            notificationService.scheduleDailyReminder(hour: reminderHour, minute: reminderMinute)
                                        } else {
                                            reminderEnabled = false
                                        }
                                    }
                                } else {
                                    notificationService.cancelDailyReminder()
                                }
                            }

                        if reminderEnabled {
                            DatePicker("Reminder Time", selection: $reminderTime, displayedComponents: .hourAndMinute)
                                .onChange(of: reminderTime) { newValue in
                                    let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                                    reminderHour = components.hour ?? 21
                                    reminderMinute = components.minute ?? 0
                                    notificationService.scheduleDailyReminder(hour: reminderHour, minute: reminderMinute)
                                }
                        }
                    } header: {
                        Text("Notifications")
                    }

                    // Sync Section
                    Section {
                        HStack {
                            Text("iCloud Sync")
                            Spacer()
                            if FileManager.default.ubiquityIdentityToken != nil {
                                Label("Active", systemImage: "checkmark.circle.fill")
                                    .font(.appCaption)
                                    .foregroundColor(.sage)
                            } else {
                                Text("Sign into iCloud")
                                    .font(.appCaption)
                                    .foregroundColor(.textTertiary)
                            }
                        }
                    } header: {
                        Text("Sync")
                    }

                    // Premium Section
                    Section {
                        if storeKitService.isPremium {
                            HStack {
                                Label("Check Premium", systemImage: "star.fill")
                                    .foregroundColor(.sage)
                                Spacer()
                                Text("Active")
                                    .font(.appCaption)
                                    .foregroundColor(.sage)
                            }
                        } else {
                            Button(action: { showPaywall = true }) {
                                HStack {
                                    Label("Upgrade to Premium", systemImage: "star.fill")
                                        .foregroundColor(.sage)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.textTertiary)
                                }
                            }
                        }

                        Button("Restore Purchases") {
                            Task { await storeKitService.restorePurchases() }
                        }
                        .foregroundColor(.sage)
                    } header: {
                        Text("Premium")
                    }

                    // Data Section
                    Section {
                        if storeKitService.isPremium {
                            Button("Export Data as CSV") {
                                exportCSV()
                            }
                            .foregroundColor(.sage)
                        } else {
                            Button(action: { showPaywall = true }) {
                                HStack {
                                    Text("Export Data as CSV")
                                    Spacer()
                                    Image(systemName: "lock.fill")
                                        .font(.appCaption)
                                        .foregroundColor(.textTertiary)
                                }
                            }
                            .foregroundColor(.sage)
                        }
                    } header: {
                        Text("Data")
                    }

                    // About Section
                    Section {
                        HStack {
                            Text("Version")
                            Spacer()
                            Text("1.0.0")
                                .foregroundColor(.textTertiary)
                        }

                        Link("Privacy Policy", destination: URL(string: "https://gist.github.com/brebribre/df275234a8756ba595057e8ed5badd7c")!)
                            .foregroundColor(.sage)
                    } header: {
                        Text("About")
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .alert("Export Successful", isPresented: $showExportSuccess) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Your mood data has been exported.")
            }
            .onAppear {
                // Sync time picker with stored values
                var components = DateComponents()
                components.hour = reminderHour
                components.minute = reminderMinute
                if let date = Calendar.current.date(from: components) {
                    reminderTime = date
                }
                Task { await notificationService.checkAuthorizationStatus() }
            }
        }
    }

    private func exportCSV() {
        let entries = MoodEntry.fetchAllEntries(in: viewContext)
        var csv = "Date,Score,Label,Note\n"

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"

        for entry in entries {
            let date = entry.date.map { dateFormatter.string(from: $0) } ?? ""
            let score = entry.score
            let label = entry.moodScore?.label ?? ""
            let note = (entry.note ?? "").replacingOccurrences(of: ",", with: ";").replacingOccurrences(of: "\n", with: " ")
            csv += "\(date),\(score),\(label),\(note)\n"
        }

        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("check-mood-data.csv")
        try? csv.write(to: tempURL, atomically: true, encoding: .utf8)

        let activityVC = UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first?.rootViewController {
            rootVC.present(activityVC, animated: true)
        }
    }
}
