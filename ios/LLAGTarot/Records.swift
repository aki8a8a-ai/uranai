import StoreKit
import WebKit

/// 占いの記録の保管（有料）。購入状態の確認と保存はすべてネイティブ側で行う。
@MainActor
final class Records: NSObject, WKScriptMessageHandlerWithReply {
    static let productID = "com.likelifeagames.llagtarot.records"

    private var unlocked = false
    private var updates: Task<Void, Never>?
    private let file = URL.applicationSupportDirectory.appending(path: "records.json")

    override init() {
        super.init()
        // 承認待ちの完了や返金などを反映する
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                await self?.refresh()
            }
        }
    }

    func userContentController(_ controller: WKUserContentController,
                               didReceive message: WKScriptMessage) async -> (Any?, String?) {
        let body = message.body as? [String: Any] ?? [:]
        await refresh()
        var status = "ok"
        switch body["cmd"] as? String {
        case "save":
            if unlocked, let entry = body["entry"] as? [String: Any] { store([entry] + load()) }
        case "update":
            if unlocked, let id = body["id"] as? String, let fields = body["fields"] as? [String: Any] {
                store(load().map { $0["id"] as? String == id ? $0.merging(fields) { _, new in new } : $0 })
            }
        case "delete":
            if let id = body["id"] as? String { store(load().filter { $0["id"] as? String != id }) }
        case "buy":
            status = await buy()
        case "restore":
            do { try await AppStore.sync() } catch { status = "error" }
            await refresh()
            if status == "ok" && !unlocked { status = "none" }
        default:
            break
        }
        let price = try? await Product.products(for: [Self.productID]).first?.displayPrice
        return (["status": status, "unlocked": unlocked, "price": price ?? "¥300",
                 "records": unlocked ? load() : []] as [String: Any], nil)
    }

    private func refresh() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == Self.productID, t.revocationDate == nil { owned = true }
        }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-forceUnlock") { owned = true }
        #endif
        unlocked = owned
    }

    private func buy() async -> String {
        do {
            guard let product = try await Product.products(for: [Self.productID]).first else { return "unavailable" }
            switch try await product.purchase() {
            case .success(let result):
                guard case .verified(let t) = result else { return "error" }
                await t.finish()
                await refresh()
                return "ok"
            case .pending: return "pending"
            case .userCancelled: return "cancel"
            @unknown default: return "error"
            }
        } catch {
            return "error"
        }
    }

    private func load() -> [[String: Any]] {
        guard let data = try? Data(contentsOf: file),
              let list = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return list
    }

    private func store(_ list: [[String: Any]]) {
        guard let data = try? JSONSerialization.data(withJSONObject: list) else { return }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
    }
}
