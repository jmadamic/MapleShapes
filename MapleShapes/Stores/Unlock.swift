import Foundation
import StoreKit

/// The one in-app purchase: a non-consumable that unlocks everything beyond the free
/// Colours sample. StoreKit 2; the verified entitlement is the source of truth, and a
/// cached flag lets the app open unlocked straight away (and offline).
@MainActor
@Observable
final class Unlock {
    static let productID = "com.mapleshapes.app.unlock"

    enum Status: Equatable { case idle, working, pending, failed(String) }

    private(set) var isUnlocked: Bool {
        didSet { defaults.set(isUnlocked, forKey: Self.cacheKey) }
    }
    private(set) var product: Product?
    private(set) var status: Status = .idle

    private let defaults: UserDefaults
    private var updates: Task<Void, Never>?
    private static let cacheKey = "unlocked"
    private static let debugKey = "debugUnlockAll"

    init(defaults: UserDefaults = .standard, listen: Bool = true) {
        self.defaults = defaults
        #if DEBUG
        // Debug builds only: launching once with `-unlockAll YES` unlocks everything without a
        // purchase and is remembered (so a developer's own phone stays unlocked);
        // `-unlockAll NO` turns it off again. Release builds never read it.
        if ProcessInfo.processInfo.arguments.contains("-unlockAll") {
            defaults.set(defaults.bool(forKey: "unlockAll"), forKey: Self.debugKey)
        }
        let forced = defaults.bool(forKey: Self.debugKey)
        #else
        let forced = false
        #endif
        isUnlocked = forced || defaults.bool(forKey: Self.cacheKey)
        guard listen else { return }
        // Purchases made elsewhere (Ask to Buy approval, Family Sharing, another device).
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                await self?.apply(result)
            }
        }
        Task {
            await refresh()
            await loadProduct()
        }
    }

    /// Colours (play and learn) is the free sample; everything else needs the unlock.
    func isAvailable(_ activity: Activity) -> Bool { isUnlocked || activity.isFree }

    /// The localised price, e.g. "$4.99" in Canada. Nil until the product loads.
    var price: String? { product?.displayPrice }

    func loadProduct() async {
        guard product == nil else { return }
        product = try? await Product.products(for: [Self.productID]).first
    }

    /// Re-reads the current entitlements. Called at launch and after a restore.
    func refresh() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                owned = true
            }
        }
        #if DEBUG
        owned = owned || defaults.bool(forKey: Self.debugKey)
        #endif
        isUnlocked = owned
    }

    func purchase() async {
        await loadProduct()
        guard let product else {
            status = .failed("The App Store isn't available right now. Please try again later.")
            return
        }
        status = .working
        do {
            switch try await product.purchase() {
            case .success(let result):
                await apply(result)
                status = isUnlocked ? .idle : .failed("The purchase couldn't be verified.")
            case .pending:
                // Ask to Buy or a payment check: the unlock arrives later through Transaction.updates.
                status = .pending
            case .userCancelled:
                status = .idle
            @unknown default:
                status = .idle
            }
        } catch {
            status = .failed(error.localizedDescription)
        }
    }

    /// "Restore purchases": syncs with the App Store, which may ask for the Apple Account password.
    func restore() async {
        status = .working
        do {
            try await AppStore.sync()
            await refresh()
            status = isUnlocked ? .idle : .failed("No earlier purchase was found for this Apple Account.")
        } catch {
            status = .failed(error.localizedDescription)
        }
    }

    func clearStatus() { if status != .working { status = .idle } }

    private func apply(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result, transaction.productID == Self.productID else { return }
        isUnlocked = transaction.revocationDate == nil
        await transaction.finish()
        if status == .pending { status = .idle }
    }
}

extension Activity {
    /// The free sample.
    var isFree: Bool { self == .colours }
}
