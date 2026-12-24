// Copyright 2023–2026 Skip

#if SKIP
import XCTest
@testable import SkipRevenue
import android.app.Activity
import android.os.Looper
import androidx.test.platform.app.InstrumentationRegistry
import com.revenuecat.purchases.PurchaseParams
import com.revenuecat.purchases.SubscriptionInfo
import com.revenuecat.purchases.models.Price
import com.revenuecat.purchases.models.StoreReplacementMode
import com.revenuecat.purchases.models.TestStoreProduct

final class SubscriptionReplacementTests: XCTestCase {
    func testNewPurchaseIgnoresReplacementMode() throws {
        for identifier in [nil, ""] as [String?] {
            let params = purchaseParams(identifier, mode: .chargeFullPrice)
            XCTAssertNil(params.oldProductId)
            XCTAssertEqual(params.replacementMode, StoreReplacementMode.WITHOUT_PRORATION)
        }
    }

    func testReplacementKeepsDefaultModeWhenOmitted() throws {
        let params = purchaseParams("monthly", mode: nil)
        XCTAssertEqual(params.oldProductId, "monthly")
        XCTAssertEqual(params.replacementMode, StoreReplacementMode.WITHOUT_PRORATION)
    }

    func testReplacementModes() throws {
        XCTAssertEqual(purchaseParams("monthly", mode: .withoutProration).replacementMode, StoreReplacementMode.WITHOUT_PRORATION)
        XCTAssertEqual(purchaseParams("monthly", mode: .withTimeProration).replacementMode, StoreReplacementMode.WITH_TIME_PRORATION)
        XCTAssertEqual(purchaseParams("monthly", mode: .chargeFullPrice).replacementMode, StoreReplacementMode.CHARGE_FULL_PRICE)
        XCTAssertEqual(purchaseParams("monthly", mode: .chargeProratedPrice).replacementMode, StoreReplacementMode.CHARGE_PRORATED_PRICE)
        XCTAssertEqual(purchaseParams("monthly", mode: .deferred).replacementMode, StoreReplacementMode.DEFERRED)
    }

    func testSubscriptionInfoPreservesProductAndPlan() throws {
        let now = java.util.Date()
        let info = SubscriptionInfo(
            productIdentifier: "pro", purchaseDate: now, originalPurchaseDate: nil,
            expiresDate: nil, store: com.revenuecat.purchases.Store.PLAY_STORE,
            unsubscribeDetectedAt: nil, isSandbox: true, billingIssuesDetectedAt: nil,
            gracePeriodExpiresDate: nil, ownershipType: com.revenuecat.purchases.OwnershipType.PURCHASED,
            periodType: com.revenuecat.purchases.PeriodType.NORMAL, refundedAt: nil,
            storeTransactionId: nil, autoResumeDate: nil, displayName: nil, price: nil,
            productPlanIdentifier: "monthly", managementURL: nil, requestDate: now
        )
        let subscription = RCFuseSubscriptionInfo(subscriptionInfo: info)

        XCTAssertEqual(subscription.productIdentifier, "pro")
        XCTAssertEqual(subscription.productPlanIdentifier, "monthly")
        XCTAssertEqual(subscription.ownershipType, RCFuseOwnershipType.purchased)
        XCTAssertNil(subscription.managementURL)
    }

    private func purchaseParams(_ identifier: String?, mode: RCFuseGoogleReplacementMode?) -> PurchaseParams {
        let product = TestStoreProduct(
            id: "yearly", name: "Pro", title: "Pro", description: "Pro",
            price: Price(formatted: "€12", amountMicros: Int64(12_000_000), currencyCode: "EUR"),
            freeTrialPricingPhase: nil
        )
        return RevenueCatFuse.shared.purchaseParams(
            PurchaseParams.Builder(makeActivity(), product),
            replacingProductId: identifier,
            replacementMode: mode
        )
    }

    private func makeActivity() -> Activity {
        if Looper.myLooper() == Looper.getMainLooper() {
            return Activity()
        }

        var activity: Activity? = nil
        InstrumentationRegistry.getInstrumentation().runOnMainSync {
            activity = Activity()
        }
        return activity!
    }
}
#endif
