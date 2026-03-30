import StoreKit
import SwiftUI

@MainActor
class StoreKitService: ObservableObject {
    @Published var products: [Product] = []
    @Published var isPremium: Bool = false
    @Published var purchaseError: String?
    @Published var isLoadingProducts: Bool = false

    private let productIds = [
        "com.check.premium.monthly",
        "com.check.premium.annual"
    ]

    private var updateListener: Task<Void, Error>?

    init() {
        updateListener = listenForTransactions()
        Task { await checkEntitlement() }
    }

    deinit {
        updateListener?.cancel()
    }

    func fetchProducts() async {
        guard !isLoadingProducts else { return }
        isLoadingProducts = true
        purchaseError = nil

        do {
            let storeProducts = try await Product.products(for: productIds)
            products = storeProducts.sorted { $0.price < $1.price }
            if products.isEmpty {
                purchaseError = "No subscription plans found. Please check your StoreKit configuration."
            }
        } catch {
            purchaseError = "Unable to load subscriptions: \(error.localizedDescription)"
            print("Failed to fetch products: \(error)")
        }

        isLoadingProducts = false
    }

    func purchase(_ product: Product) async -> Bool {
        purchaseError = nil
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await checkEntitlement()
                return true
            case .userCancelled:
                return false
            case .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            purchaseError = error.localizedDescription
            return false
        }
    }

    func restorePurchases() async {
        do {
            try await AppStore.sync()
            purchaseError = nil
        } catch {
            purchaseError = "Restore unavailable: \(error.localizedDescription)"
        }
        await checkEntitlement()
    }

    func checkEntitlement() async {
        for await result in Transaction.currentEntitlements {
            if let transaction = try? checkVerified(result) {
                if productIds.contains(transaction.productID) {
                    isPremium = true
                    return
                }
            }
        }
        isPremium = false
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.failedVerification
        case .verified(let safe):
            return safe
        }
    }

    private nonisolated func listenForTransactions() -> Task<Void, Error> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                guard let self = self else { return }
                if let transaction = try? await self.checkVerified(result) {
                    await transaction.finish()
                    await self.checkEntitlement()
                }
            }
        }
    }

    enum StoreError: Error {
        case failedVerification
    }

    var monthlyProduct: Product? {
        products.first { $0.id == "com.check.premium.monthly" }
    }

    var annualProduct: Product? {
        products.first { $0.id == "com.check.premium.annual" }
    }
}

// MARK: - Product Trial Helpers
extension Product {
    var hasFreeTrial: Bool {
        guard let intro = subscription?.introductoryOffer else { return false }
        return intro.paymentMode == .freeTrial
    }

    var trialDays: Int? {
        guard let intro = subscription?.introductoryOffer,
              intro.paymentMode == .freeTrial else { return nil }
        let period = intro.period
        switch period.unit {
        case .day: return period.value
        case .week: return period.value * 7
        case .month: return period.value * 30
        case .year: return period.value * 365
        @unknown default: return nil
        }
    }

    var trialDisplayText: String? {
        guard let days = trialDays else { return nil }
        return "\(days)-day free trial, then \(displayPrice)/\(subscriptionPeriodText)"
    }

    var trialButtonText: String {
        if hasFreeTrial {
            return "Start Free Trial"
        }
        return "Subscribe"
    }

    private var subscriptionPeriodText: String {
        guard let period = subscription?.subscriptionPeriod else { return "" }
        switch period.unit {
        case .month: return period.value == 1 ? "month" : "\(period.value) months"
        case .year: return period.value == 1 ? "year" : "\(period.value) years"
        case .week: return period.value == 1 ? "week" : "\(period.value) weeks"
        case .day: return period.value == 1 ? "day" : "\(period.value) days"
        @unknown default: return ""
        }
    }
}
