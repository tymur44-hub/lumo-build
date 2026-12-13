import Foundation
import StoreKit
import Observation

@MainActor @Observable
final class ApplePurchases {
    static let shared = ApplePurchases()
    private(set) var products: [Product] = []
    private(set) var busy = false
    var notice = ""
    func product(_ plan: StudioPlan) -> Product? { products.first { $0.id == plan.productID } }
    func load() async {
        do { products = try await Product.products(for: StudioPlan.allCases.map(\.productID)) }
        catch { notice = "Не удалось загрузить цены App Store." }
    }
    func buy(_ plan: StudioPlan) async {
        guard !busy, StudioAccess.shared.appleAvailable, let product=product(plan),
              let id=WorkspaceAccount.shared.userID.flatMap(UUID.init(uuidString:)) else { return }
        busy=true;notice="";defer{busy=false}
        do {
            switch try await product.purchase(options:[.appAccountToken(id)]) {
            case .success(let result): await accept(result)
            case .pending: notice="Покупка ожидает подтверждения Apple."
            case .userCancelled: break
            @unknown default: notice="Неизвестный результат покупки."
            }
        } catch {notice="Не удалось завершить покупку. Повторите проверку позже."}
    }
    func accept(_ result: VerificationResult<StoreKit.Transaction>) async {
        guard case .verified(let transaction)=result,
              StudioPlan.allCases.contains(where:{$0.productID==transaction.productID}),
              let id=WorkspaceAccount.shared.userID.flatMap(UUID.init(uuidString:)),
              transaction.appAccountToken==id else {return}
        guard transaction.revocationDate==nil, let expiry=transaction.expirationDate, expiry>Date() else {
            await StudioAccess.shared.refresh(); await transaction.finish(); return
        }
        do {
            try await StudioAccess.shared.syncApple(transaction.id)
            await transaction.finish()
            notice="Подписка подтверждена сервером."
        } catch {notice="Покупка получена; сервер пока не подтвердил доступ. Восстановите покупки позже."}
    }
    func reconcile() async {
        for await result in StoreKit.Transaction.unfinished { await accept(result) }
        for await result in StoreKit.Transaction.currentEntitlements { await accept(result) }
    }
    func listen() async {
        for await result in StoreKit.Transaction.updates { await accept(result) }
    }
    func restore() async {
        guard !busy else{return};busy=true;defer{busy=false}
        do {try await AppStore.sync();await reconcile();await StudioAccess.shared.refresh()}
        catch {notice="Не удалось восстановить покупки."}
    }
}
