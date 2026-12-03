import Combine
import Foundation
import StoreKit
import SwiftUI

final class QuarryStoreScoreBroker: ObservableObject {
    static let shared = QuarryStoreScoreBroker()

    private var appLaunchCount: Int {
        get { UserDefaults.standard.integer(forKey: HearthGlyphLane.fromBytes(HearthMarkZeta.launchCountKey)) }
        set { UserDefaults.standard.set(newValue, forKey: HearthGlyphLane.fromBytes(HearthMarkZeta.launchCountKey)) }
    }

    private var lastRatingRequest: Double {
        get {
            let key = HearthGlyphLane.fromBytes(HearthMarkZeta.lastRatingKey)
            let value = UserDefaults.standard.double(forKey: key)
            return value == 0 ? Date.distantPast.timeIntervalSince1970 : value
        }
        set { UserDefaults.standard.set(newValue, forKey: HearthGlyphLane.fromBytes(HearthMarkZeta.lastRatingKey)) }
    }

    private var ratingRequestCount: Int {
        get { UserDefaults.standard.integer(forKey: HearthGlyphLane.fromBytes(HearthMarkZeta.ratingCountKey)) }
        set { UserDefaults.standard.set(newValue, forKey: HearthGlyphLane.fromBytes(HearthMarkZeta.ratingCountKey)) }
    }

    private let minLaunchesBeforeRating = 2
    private let minDaysBetweenRequests = 1.0
    private let maxRatingRequests = 5
    private var hasShowedRating = false

    private init() {}

    func quarryIncrementInAppReviewAppLaunchCount() {
        appLaunchCount += 1
    }

    func quarryCanPresentInAppRatingRequest() -> Bool {
        let daysSinceLastRequest = Date().timeIntervalSince1970 - lastRatingRequest
        let meets = appLaunchCount >= minLaunchesBeforeRating &&
        (daysSinceLastRequest / 86400) >= minDaysBetweenRequests &&
        ratingRequestCount < maxRatingRequests &&
        !hasShowedRating

        return meets
    }

    func quarryPresentInAppStoreReviewIfPossible() {
        guard let scene = UIApplication.shared.connectedScenes.first(where: {
            $0.activationState == .foregroundActive || $0.activationState == .foregroundInactive
        }) as? UIWindowScene else { return }

        SKStoreReviewController.requestReview(in: scene)
        lastRatingRequest = Date().timeIntervalSince1970
        ratingRequestCount += 1
    }

    func quarryRequestInAppReviewAfterEligibilityDelay() {
        guard quarryCanPresentInAppRatingRequest() else { return }
        hasShowedRating = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            self?.quarryPresentInAppStoreReviewIfPossible()
        }
    }
}
