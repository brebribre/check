import SwiftUI

struct OnboardingView: View {
    @AppStorage("onboardingComplete") private var onboardingComplete = false
    @AppStorage("reminderHour") private var reminderHour = 21
    @AppStorage("reminderMinute") private var reminderMinute = 0
    @AppStorage("reminderEnabled") private var reminderEnabled = true

    @State private var currentPage = 0
    @State private var selectedTime = Calendar.current.date(from: DateComponents(hour: 21, minute: 0)) ?? Date()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.appBackground
                .ignoresSafeArea()

            VStack {
                // Skip button
                HStack {
                    Spacer()
                    if currentPage < 2 {
                        Button("Skip") {
                            completeOnboarding()
                        }
                        .font(.appBody)
                        .foregroundColor(.textTertiary)
                        .padding(.trailing, 24)
                    }
                }
                .frame(height: 44)

                TabView(selection: $currentPage) {
                    // Card 1
                    OnboardingCard(
                        emoji: "👋",
                        headline: "One tap. Once a day.",
                        bodyText: "30 seconds to check in. A year to understand yourself.",
                        buttonTitle: "Next",
                        action: { withAnimation { currentPage = 1 } }
                    )
                    .tag(0)

                    // Card 2
                    OnboardingCard(
                        emoji: "🔒",
                        headline: "Your data stays yours.",
                        bodyText: "Everything lives on your device and iCloud. We see nothing.",
                        buttonTitle: "Next",
                        action: { withAnimation { currentPage = 2 } }
                    )
                    .tag(1)

                    // Card 3 - Time Picker
                    VStack(spacing: 32) {
                        Spacer()

                        Text("⏰")
                            .font(.system(size: 56))

                        Text("What time works for you?")
                            .font(.system(.title, design: .serif, weight: .bold))
                            .foregroundColor(.textPrimary)
                            .multilineTextAlignment(.center)

                        DatePicker("Reminder Time", selection: $selectedTime, displayedComponents: .hourAndMinute)
                            .datePickerStyle(WheelDatePickerStyle())
                            .labelsHidden()
                            .frame(maxHeight: 200)

                        Spacer()

                        Button(action: {
                            let components = Calendar.current.dateComponents([.hour, .minute], from: selectedTime)
                            reminderHour = components.hour ?? 21
                            reminderMinute = components.minute ?? 0
                            reminderEnabled = true

                            Task {
                                let service = NotificationService.shared
                                let granted = await service.requestPermission()
                                if granted {
                                    service.scheduleDailyReminder(hour: reminderHour, minute: reminderMinute)
                                }
                            }

                            completeOnboarding()
                        }) {
                            Text("Get Started")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.sage)
                                .cornerRadius(14)
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 48)
                    }
                    .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .animation(reduceMotion ? .none : .easeInOut(duration: 0.3), value: currentPage)
            }
        }
    }

    private func completeOnboarding() {
        onboardingComplete = true
    }
}

// MARK: - Onboarding Card
struct OnboardingCard: View {
    let emoji: String
    let headline: String
    let bodyText: String
    let buttonTitle: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            Text(emoji)
                .font(.system(size: 56))

            Text(headline)
                .font(.system(.title, design: .serif, weight: .bold))
                .foregroundColor(.textPrimary)
                .multilineTextAlignment(.center)

            Text(bodyText)
                .font(.appBody)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Spacer()

            Button(action: action) {
                HStack {
                    Text(buttonTitle)
                    Image(systemName: "arrow.right")
                }
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.sage)
                .cornerRadius(14)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 48)
        }
    }
}
