import SwiftUI

struct CalendarScreenView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject var storeKitService: StoreKitService
    @StateObject private var viewModel = CalendarViewModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        // Header Stats Bar
                        StatsBarView()
                            .padding(.horizontal, 16)

                        // Month Navigation
                        HStack {
                            Button(action: {
                                viewModel.goToPreviousMonth()
                                viewModel.loadEntries(context: viewContext)
                            }) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.sage)
                            }

                            Spacer()

                            Text(viewModel.monthTitle)
                                .font(.system(.title2, design: .serif, weight: .semibold))
                                .foregroundColor(.textPrimary)

                            Spacer()

                            Button(action: {
                                viewModel.goToNextMonth()
                                viewModel.loadEntries(context: viewContext)
                            }) {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(viewModel.canGoNext() ? .sage : .textTertiary)
                            }
                            .disabled(!viewModel.canGoNext())
                        }
                        .padding(.horizontal, 24)

                        // Weekday headers
                        LazyVGrid(columns: columns, spacing: 4) {
                            ForEach(viewModel.weekdayHeaders, id: \.self) { day in
                                Text(day)
                                    .font(.appCaption)
                                    .foregroundColor(.textTertiary)
                                    .frame(height: 24)
                            }
                        }
                        .padding(.horizontal, 16)

                        // Calendar grid
                        if viewModel.isMonthLocked(isPremium: storeKitService.isPremium) {
                            // Locked month
                            ZStack {
                                calendarGrid
                                    .blur(radius: 6)
                                    .opacity(0.5)

                                VStack(spacing: 12) {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 28))
                                        .foregroundColor(.sage)
                                    Text("Unlock History")
                                        .font(.system(size: 17, weight: .semibold))
                                        .foregroundColor(.textPrimary)
                                    Text("Get Premium to see all your past months")
                                        .font(.appCaption)
                                        .foregroundColor(.textSecondary)
                                }
                                .padding(24)
                                .background(Color.white.opacity(0.9))
                                .cornerRadius(16)
                            }
                        } else {
                            calendarGrid
                        }

                        // Empty state
                        if viewModel.entries.isEmpty && !viewModel.isMonthLocked(isPremium: storeKitService.isPremium) {
                            VStack(spacing: 16) {
                                Text("😊")
                                    .font(.system(size: 48))
                                Text("Start your first check-in today.")
                                    .font(.appBody)
                                    .foregroundColor(.textSecondary)
                            }
                            .padding(.top, 32)
                        }
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Calendar")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $viewModel.showEntryDetail) {
                if let entry = viewModel.selectedEntry {
                    EntryDetailView(entry: entry, onDelete: {
                        viewModel.showEntryDetail = false
                        viewModel.loadEntries(context: viewContext)
                    })
                }
            }
        }
        .onAppear {
            viewModel.loadEntries(context: viewContext)
        }
    }

    private var calendarGrid: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(Array(viewModel.daysInMonth.enumerated()), id: \.offset) { index, date in
                if let date = date {
                    CalendarDayCell(
                        date: date,
                        entry: viewModel.entries[Calendar.current.startOfDay(for: date)],
                        isToday: viewModel.isToday(date),
                        isFuture: viewModel.isFuture(date)
                    ) {
                        viewModel.selectEntry(for: date)
                    }
                    .animation(
                        reduceMotion ? .none : .easeInOut(duration: 0.2).delay(Double(index) * 0.02),
                        value: viewModel.entries.count
                    )
                } else {
                    Color.clear
                        .frame(height: 44)
                }
            }
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - Calendar Day Cell
struct CalendarDayCell: View {
    let date: Date
    let entry: MoodEntry?
    let isToday: Bool
    let isFuture: Bool
    let onTap: () -> Void

    private var dayNumber: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }

    var body: some View {
        Button(action: onTap) {
            ZStack {
                if let entry = entry, let mood = entry.moodScore {
                    Circle()
                        .fill(mood.color)
                        .frame(width: 38, height: 38)
                } else if isToday {
                    Circle()
                        .stroke(Color.sage, lineWidth: 2)
                        .frame(width: 38, height: 38)
                } else {
                    Circle()
                        .stroke(Color.textTertiary.opacity(0.3), lineWidth: 1)
                        .frame(width: 38, height: 38)
                }

                Text(dayNumber)
                    .font(.system(size: 14, weight: entry != nil ? .semibold : .regular))
                    .foregroundColor(
                        entry != nil ? .white :
                        isFuture ? .textTertiary.opacity(0.4) :
                        .textPrimary
                    )
            }
            .frame(height: 44)
        }
        .disabled(isFuture || entry == nil)
        .buttonStyle(.plain)
    }
}

// MARK: - Stats Bar
struct StatsBarView: View {
    @Environment(\.managedObjectContext) private var viewContext

    var body: some View {
        HStack(spacing: 0) {
            StatItem(
                value: formattedAverage,
                label: "This week"
            )

            Divider()
                .frame(height: 32)

            StatItem(
                value: "\(MoodEntry.currentStreak(in: viewContext))",
                label: "Day streak"
            )

            Divider()
                .frame(height: 32)

            StatItem(
                value: formattedCompletion,
                label: "This month"
            )
        }
        .padding(.vertical, 12)
        .background(Color.white)
        .cornerRadius(12)
    }

    private var formattedAverage: String {
        guard let avg = MoodEntry.sevenDayAverage(in: viewContext) else { return "--" }
        return String(format: "%.1f", avg)
    }

    private var formattedCompletion: String {
        let pct = MoodEntry.monthCompletion(for: Date(), in: viewContext)
        return "\(Int(pct * 100))%"
    }
}

struct StatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.textPrimary)
            Text(label)
                .font(.appCaption)
                .foregroundColor(.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }
}
