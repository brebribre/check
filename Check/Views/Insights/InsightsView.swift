import SwiftUI
import Charts

struct InsightsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject var storeKitService: StoreKitService
    @StateObject private var viewModel = InsightsViewModel()

    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground
                    .ignoresSafeArea()

                if !storeKitService.isPremium {
                    // Locked state
                    VStack(spacing: 20) {
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 48))
                            .foregroundColor(.sage)

                        Text("Unlock Insights")
                            .font(.system(.title2, design: .serif, weight: .semibold))
                            .foregroundColor(.textPrimary)

                        Text("See your mood patterns, trends, and most-used words with Premium.")
                            .font(.appBody)
                            .foregroundColor(.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)

                        Button(action: { showPaywall = true }) {
                            Text("Get Premium")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 32)
                                .padding(.vertical, 14)
                                .background(Color.sage)
                                .cornerRadius(12)
                        }
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            // Best Day of Week
                            InsightCard(title: "Best Day of Week") {
                                Chart(viewModel.weekdayAverages, id: \.weekday) { item in
                                    BarMark(
                                        x: .value("Day", viewModel.weekdayName(item.weekday)),
                                        y: .value("Average", item.average)
                                    )
                                    .foregroundStyle(Color.sage.gradient)
                                    .cornerRadius(4)
                                }
                                .chartYScale(domain: 0...5)
                                .frame(height: 180)
                            }

                            // Monthly Trend
                            if viewModel.monthlyAverages.count >= 2 {
                                InsightCard(title: "Monthly Trend") {
                                    Chart(viewModel.monthlyAverages, id: \.month) { item in
                                        LineMark(
                                            x: .value("Month", viewModel.monthName(item.month)),
                                            y: .value("Average", item.average)
                                        )
                                        .foregroundStyle(Color.sage)
                                        .interpolationMethod(.catmullRom)

                                        PointMark(
                                            x: .value("Month", viewModel.monthName(item.month)),
                                            y: .value("Average", item.average)
                                        )
                                        .foregroundStyle(Color.sage)
                                    }
                                    .chartYScale(domain: 0...5)
                                    .frame(height: 180)
                                }
                            }

                            // Your Patterns
                            if !viewModel.insights.isEmpty {
                                InsightCard(title: "Your Patterns") {
                                    VStack(alignment: .leading, spacing: 8) {
                                        ForEach(viewModel.insights, id: \.self) { insight in
                                            HStack(alignment: .top, spacing: 8) {
                                                Circle()
                                                    .fill(Color.sage)
                                                    .frame(width: 6, height: 6)
                                                    .padding(.top, 6)
                                                Text(insight)
                                                    .font(.appBody)
                                                    .foregroundColor(.textSecondary)
                                            }
                                        }
                                    }
                                }
                            }

                            // Most Used Words
                            if !viewModel.topWords.isEmpty {
                                InsightCard(title: "Most Used Words") {
                                    FlowLayout(spacing: 8) {
                                        ForEach(viewModel.topWords, id: \.word) { item in
                                            Text(item.word)
                                                .font(.system(size: wordFontSize(count: item.count), weight: .medium))
                                                .foregroundColor(.sage.opacity(wordOpacity(count: item.count)))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("Insights")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
        }
        .onAppear {
            if storeKitService.isPremium {
                viewModel.loadData(context: viewContext)
            }
        }
        .onChange(of: storeKitService.isPremium) { newValue in
            if newValue {
                viewModel.loadData(context: viewContext)
            }
        }
    }

    private func wordFontSize(count: Int) -> CGFloat {
        let maxCount = viewModel.topWords.first?.count ?? 1
        let ratio = Double(count) / Double(maxCount)
        return CGFloat(14 + ratio * 14) // 14-28pt range
    }

    private func wordOpacity(count: Int) -> Double {
        let maxCount = viewModel.topWords.first?.count ?? 1
        let ratio = Double(count) / Double(maxCount)
        return 0.5 + ratio * 0.5
    }
}

// MARK: - Insight Card
struct InsightCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.textPrimary)

            content
        }
        .padding(20)
        .background(Color.cardBackground)
        .cornerRadius(16)
    }
}
