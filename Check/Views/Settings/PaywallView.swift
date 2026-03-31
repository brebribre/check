import SwiftUI
import StoreKit

struct PaywallView: View {
    @EnvironmentObject var storeKitService: StoreKitService
    @Environment(\.dismiss) private var dismiss
    @State private var selectedProduct: Product?
    @State private var isPurchasing = false

    private var defaultProduct: Product? {
        storeKitService.annualProduct ?? storeKitService.monthlyProduct
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Header
                        VStack(spacing: 8) {
                            Text("Check Premium")
                                .font(.system(.title, design: .serif, weight: .bold))
                                .foregroundColor(.textPrimary)

                            Text("Unlock your full mood history")
                                .font(.appBody)
                                .foregroundColor(.textSecondary)
                        }
                        .padding(.top, 16)

                        // Benefits
                        VStack(spacing: 16) {
                            PremiumBenefitRow(icon: "calendar", title: "Unlimited History", subtitle: "See all your past months")
                            PremiumBenefitRow(icon: "chart.bar.fill", title: "Insights & Patterns", subtitle: "Discover your mood trends")
                            PremiumBenefitRow(icon: "tag.fill", title: "Context Tags", subtitle: "Track what affects your mood")
                        }
                        .padding(.horizontal, 24)

                        // Product Options
                        VStack(spacing: 12) {
                            if storeKitService.isLoadingProducts {
                                ProgressView("Loading plans...")
                                    .foregroundColor(.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(16)
                                    .background(Color.cardBackground)
                                    .cornerRadius(12)
                            } else if storeKitService.products.isEmpty {
                                VStack(spacing: 12) {
                                    Text(storeKitService.purchaseError ?? "No plans available")
                                        .font(.appCaption)
                                        .foregroundColor(.textSecondary)
                                        .multilineTextAlignment(.center)

                                    Button("Retry") {
                                        Task { await storeKitService.fetchProducts() }
                                    }
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.sage)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(16)
                                .background(Color.cardBackground)
                                .cornerRadius(12)
                            } else {
                                if let annual = storeKitService.annualProduct {
                                    ProductOptionCard(
                                        product: annual,
                                        isSelected: selectedProduct?.id == annual.id,
                                        badge: "Save 58%"
                                    ) {
                                        selectedProduct = annual
                                    }
                                }

                                if let monthly = storeKitService.monthlyProduct {
                                    ProductOptionCard(
                                        product: monthly,
                                        isSelected: selectedProduct?.id == monthly.id,
                                        badge: nil
                                    ) {
                                        selectedProduct = monthly
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 24)

                        // Trial info
                        if let selected = selectedProduct,
                           let trialText = selected.trialDisplayText {
                            Text(trialText)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.sage)
                                .padding(.horizontal, 24)
                        }

                        // Purchase Button
                        Button(action: {
                            guard let product = selectedProduct else { return }
                            isPurchasing = true
                            Task {
                                let success = await storeKitService.purchase(product)
                                isPurchasing = false
                                if success { dismiss() }
                            }
                        }) {
                            if isPurchasing {
                                ProgressView()
                                    .tint(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                            } else {
                                Text(selectedProduct?.trialButtonText ?? "Subscribe")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                            }
                        }
                        .background(selectedProduct != nil ? Color.sage : Color.textTertiary)
                        .cornerRadius(14)
                        .disabled(selectedProduct == nil || isPurchasing)
                        .padding(.horizontal, 24)

                        // Legal text for trial
                        if let selected = selectedProduct, selected.hasFreeTrial {
                            Text("After your free trial, your subscription will automatically renew at \(selected.displayPrice) unless cancelled at least 24 hours before the end of the trial period.")
                                .font(.system(size: 11))
                                .foregroundColor(.textTertiary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }

                        // Restore
                        Button("Restore Purchases") {
                            Task { await storeKitService.restorePurchases() }
                        }
                        .font(.appCaption)
                        .foregroundColor(.textTertiary)

                        if let error = storeKitService.purchaseError {
                            Text(error)
                                .font(.appCaption)
                                .foregroundColor(.mood1)
                                .padding(.horizontal, 24)
                        }
                    }
                    .padding(.bottom, 32)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundColor(.sage)
                }
            }
        }
        .onAppear {
            Task { await storeKitService.fetchProducts() }
            if selectedProduct == nil {
                selectedProduct = defaultProduct
            }
        }
        .onChange(of: storeKitService.products) { _ in
            // Ensure a valid default is selected after async product load.
            if selectedProduct == nil || !storeKitService.products.contains(where: { $0.id == selectedProduct?.id }) {
                selectedProduct = defaultProduct
            }
        }
    }
}

// MARK: - Benefit Row
struct PremiumBenefitRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.sage)
                .frame(width: 40, height: 40)
                .background(Color.sageFill)
                .cornerRadius(10)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.textPrimary)
                Text(subtitle)
                    .font(.appCaption)
                    .foregroundColor(.textSecondary)
            }

            Spacer()
        }
    }
}

// MARK: - Product Option Card
struct ProductOptionCard: View {
    let product: Product
    let isSelected: Bool
    let badge: String?
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(product.displayName)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.textPrimary)

                        if let badge = badge {
                            Text(badge)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color.sage)
                                .cornerRadius(6)
                        }
                    }

                    Text(product.description)
                        .font(.appCaption)
                        .foregroundColor(.textSecondary)
                }

                Spacer()

                Text(product.displayPrice)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.textPrimary)
            }
            .padding(16)
            .background(isSelected ? Color.sageFill : Color.cardBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.sage : Color.textTertiary.opacity(0.3), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}
