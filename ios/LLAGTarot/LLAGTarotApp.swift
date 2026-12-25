import SwiftUI
import WebKit

@main
struct LLAGTarotApp: App {
    var body: some Scene {
        WindowGroup {
            WebAppView()
                .ignoresSafeArea()
                .background(Color("LaunchBackground").ignoresSafeArea())
                .preferredColorScheme(.dark)
        }
    }
}

/// 同梱した Web アプリ（app/ と assets/）を表示する。オフラインでも起動する。
struct WebAppView: UIViewRepresentable {
    @MainActor final class Coordinator {
        let haptics = Haptics()
        let records = Records()
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        // カードやボタンのタップで触覚フィードバックを返す
        let script = """
        document.addEventListener('click', e => {
          const t = e.target.closest('.tcard, button');
          if (t) window.webkit.messageHandlers.haptic.postMessage(t.classList.contains('tcard') ? 'card' : 'button');
        }, true);
        """
        config.userContentController.addUserScript(
            WKUserScript(source: script, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        config.userContentController.add(context.coordinator.haptics, name: "haptic")
        config.userContentController.addScriptMessageHandler(context.coordinator.records, contentWorld: .page, name: "records")

        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = UIColor(named: "LaunchBackground")
        web.scrollView.backgroundColor = UIColor(named: "LaunchBackground")
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.allowsLinkPreview = false

        let root = Bundle.main.bundleURL
        web.loadFileURL(root.appendingPathComponent("app/index.html"), allowingReadAccessTo: root)
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

final class Haptics: NSObject, WKScriptMessageHandler {
    private let card = UIImpactFeedbackGenerator(style: .medium)
    private let button = UIImpactFeedbackGenerator(style: .light)

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        (message.body as? String == "card" ? card : button).impactOccurred()
    }
}
