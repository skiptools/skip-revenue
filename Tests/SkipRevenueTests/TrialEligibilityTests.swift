// Copyright 2023–2026 Skip

#if SKIP
import XCTest
@testable import SkipRevenue
import com.android.billingclient.api.ProductDetails
import com.revenuecat.purchases.ProductType
import com.revenuecat.purchases.models.GoogleStoreProduct
import com.revenuecat.purchases.models.GoogleSubscriptionOption
import com.revenuecat.purchases.models.Period
import com.revenuecat.purchases.models.Price
import com.revenuecat.purchases.models.PricingPhase
import com.revenuecat.purchases.models.RecurrenceMode
import com.revenuecat.purchases.models.SubscriptionOptions

final class TrialEligibilityTests: XCTestCase {
    func testOnlyThePurchasedOptionDeterminesEligibility() throws {
        for tag in ["rc-ignore-offer", "rc-customer-center"] {
            let product = subscription("monthly", trialTag: tag)
            XCTAssertNotNil(product.subscriptionOptions?.freeTrial)
            let result = RevenueCatFuse.shared.trialEligibility(productIdentifiers: ["pro"], products: [product])
            XCTAssertEqual(result["pro"]?.status, RCFuseIntroEligibilityStatus.ineligible)
        }
    }

    func testTrialOnOnePlanDoesNotApplyToOtherPlans() throws {
        let result = RevenueCatFuse.shared.trialEligibility(
            productIdentifiers: ["pro", "pro:monthly", "pro:annual", "pro:missing", "other"],
            products: [subscription("annual"), subscription("monthly", trialTag: "rc-ignore-offer")]
        )

        XCTAssertEqual(result["pro"]?.status, RCFuseIntroEligibilityStatus.eligible)
        XCTAssertEqual(result["pro:annual"]?.status, RCFuseIntroEligibilityStatus.eligible)
        XCTAssertEqual(result["pro:monthly"]?.status, RCFuseIntroEligibilityStatus.ineligible)
        XCTAssertEqual(result["pro:missing"]?.status, RCFuseIntroEligibilityStatus.unknown)
        XCTAssertEqual(result["other"]?.status, RCFuseIntroEligibilityStatus.unknown)
    }

    func testNoOfferingsReturnsUnknown() throws {
        let result = RevenueCatFuse.shared.trialEligibility(productIdentifiers: ["pro"], products: [])
        XCTAssertEqual(result["pro"]?.status, RCFuseIntroEligibilityStatus.unknown)
    }

    private func subscription(_ plan: String, trialTag: String? = nil) -> GoogleStoreProduct {
        let constructor = java.lang.Class.forName("com.android.billingclient.api.ProductDetails").getDeclaredConstructor(java.lang.Class.forName("java.lang.String"))
        constructor.setAccessible(true)
        let details = constructor.newInstance(#"{"productId":"pro","type":"subs","title":"Pro","name":"Pro","description":"Pro"}"#) as! ProductDetails
        let price = Price(formatted: "€12", amountMicros: Int64(12_000_000), currencyCode: "EUR")
        let period = Period(value: 1, unit: Period.Unit.MONTH, iso8601: "P1M")
        let paid = PricingPhase(billingPeriod: period, recurrenceMode: RecurrenceMode.INFINITE_RECURRING, billingCycleCount: nil, price: price)
        let free = PricingPhase(
            billingPeriod: Period(value: 7, unit: Period.Unit.DAY, iso8601: "P7D"),
            recurrenceMode: RecurrenceMode.FINITE_RECURRING, billingCycleCount: 1,
            price: Price(formatted: "Free", amountMicros: Int64(0), currencyCode: "EUR")
        )
        let base = GoogleSubscriptionOption(
            productId: "pro", basePlanId: plan, offerId: nil, pricingPhases: listOf(paid),
            tags: listOf(), productDetails: details, offerToken: "base"
        )
        let trial = GoogleSubscriptionOption(
            productId: "pro", basePlanId: plan, offerId: "trial", pricingPhases: listOf(free, paid),
            tags: trialTag == nil ? listOf() : listOf(trialTag!), productDetails: details, offerToken: "trial"
        )
        let options = SubscriptionOptions(listOf(base, trial))
        return GoogleStoreProduct(
            productId: "pro", basePlanId: plan, type: ProductType.SUBS, price: price,
            name: "Pro", title: "Pro", description: "Pro", period: period,
            subscriptionOptions: options, defaultOption: options.defaultOffer, productDetails: details
        )
    }
}
#endif
