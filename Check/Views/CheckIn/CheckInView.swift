import SwiftUI

struct CheckInView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var viewModel = CheckInViewModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var switchToCalendar: () -> Void

    @State private var showNote = false
    @State private var animateCheckmark = false
    @State private var showConfetti = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground
                    .ignoresSafeArea()

                VStack(spacing: 32) {
                    Spacer()

                    // Greeting
                    Text(GreetingHelper.greeting())
                        .font(.system(.title, design: .serif, weight: .semibold))
                        .foregroundColor(.textPrimary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)

                    // Emoji Scale
                    HStack(spacing: 20) {
                        ForEach(MoodScore.allCases, id: \.rawValue) { mood in
                            EmojiButton(
                                mood: mood,
                                isSelected: viewModel.selectedScore == mood,
                                anySelected: viewModel.selectedScore != nil
                            ) {
                                withAnimation(reduceMotion ? .none : .spring(response: 0.3, dampingFraction: 0.6)) {
                                    viewModel.selectedScore = mood
                                    viewModel.triggerHaptic()
                                    if !showNote {
                                        showNote = true
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    // Selected mood label
                    if let score = viewModel.selectedScore {
                        Text(score.label)
                            .font(.appBody)
                            .foregroundColor(score.color)
                            .transition(.opacity)
                    }

                    // Optional note
                    if showNote {
                        VStack(alignment: .trailing, spacing: 4) {
                            TextField("What shaped today? (optional)", text: $viewModel.noteText, axis: .vertical)
                                .font(.appBody)
                                .foregroundColor(.textPrimary)
                                .padding(16)
                                .background(Color.cardBackground)
                                .cornerRadius(12)
                                .lineLimit(3...6)

                            if viewModel.noteText.count > 240 {
                                Text("\(viewModel.noteText.count)/280")
                                    .font(.appCaption)
                                    .foregroundColor(viewModel.noteText.count > 280 ? .mood1 : .textTertiary)
                            }
                        }
                        .padding(.horizontal, 24)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }

                    Spacer()

                    // Done / Update button
                    if viewModel.selectedScore != nil {
                        Button(action: {
                            viewModel.save(context: viewContext)

                            if viewModel.isFirstEverCheckIn {
                                showConfetti = true
                            } else {
                                animateCheckmark = true
                            }

                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                                switchToCalendar()
                            }
                        }) {
                            Text(viewModel.isExistingEntry ? "Update" : "Done")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.sage)
                                .cornerRadius(14)
                        }
                        .disabled(viewModel.noteText.count > 280)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 16)
                        .transition(.opacity)
                    }
                }

                // Checkmark overlay
                if animateCheckmark {
                    CheckmarkOverlay()
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                                animateCheckmark = false
                            }
                        }
                }

                // Confetti overlay for first check-in
                if showConfetti {
                    ConfettiOverlay()
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                                showConfetti = false
                            }
                        }
                }
            }
            .animation(reduceMotion ? .none : .easeInOut(duration: 0.25), value: viewModel.selectedScore)
            .animation(reduceMotion ? .none : .easeInOut(duration: 0.25), value: showNote)
        }
        .onAppear {
            viewModel.loadTodayEntry(context: viewContext)
            if viewModel.isExistingEntry {
                showNote = true
            }
        }
    }
}

// MARK: - Emoji Button
struct EmojiButton: View {
    let mood: MoodScore
    let isSelected: Bool
    let anySelected: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            Text(mood.emoji)
                .font(.system(size: 40))
                .scaleEffect(isSelected ? 1.3 : 1.0)
                .opacity(anySelected && !isSelected ? 0.4 : 1.0)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(mood.label) - \(mood.rawValue) out of 5")
        .animation(reduceMotion ? .none : .spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
    }
}

// MARK: - Checkmark Overlay
struct CheckmarkOverlay: View {
    @State private var scale: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.overlayBackground.opacity(0.1)
                .ignoresSafeArea()

            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundColor(.sage)
                .scaleEffect(scale)
                .onAppear {
                    withAnimation(reduceMotion ? .none : .spring(response: 0.4, dampingFraction: 0.6)) {
                        scale = 1.0
                    }
                }
        }
    }
}

// MARK: - Simple Confetti Overlay
struct ConfettiOverlay: View {
    @State private var particles: [(id: Int, x: CGFloat, y: CGFloat, color: Color, rotation: Double)] = []
    @State private var animate = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let colors: [Color] = [.sage, .mood2, .mood4, .sageLight, .mood1]

    var body: some View {
        ZStack {
            if !reduceMotion {
                ForEach(particles, id: \.id) { particle in
                    Circle()
                        .fill(particle.color)
                        .frame(width: 8, height: 8)
                        .offset(
                            x: animate ? particle.x : 0,
                            y: animate ? particle.y : -100
                        )
                        .rotationEffect(.degrees(animate ? particle.rotation : 0))
                        .opacity(animate ? 0 : 1)
                }
            }
        }
        .onAppear {
            particles = (0..<30).map { i in
                (
                    id: i,
                    x: CGFloat.random(in: -150...150),
                    y: CGFloat.random(in: 100...400),
                    color: colors.randomElement()!,
                    rotation: Double.random(in: 0...360)
                )
            }
            withAnimation(.easeOut(duration: 1.0)) {
                animate = true
            }
        }
    }
}
