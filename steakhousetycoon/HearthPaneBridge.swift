import SwiftUI
import WebKit

struct QuarryViewportBridge: UIViewRepresentable {
    let url: String
    let viewModel: QuarryFlowDirector
    private let viewportAgentToken = quarryMakeViewportUserAgentString()

    func makeUIView(context: Context) -> WKWebView {
        let viewportSurface = WKWebView(
            frame: .zero,
            configuration: quarryBuildViewportKitConfiguration()
        )
        quarryApplyViewport(viewportSurface, coordinator: context.coordinator)
        quarryLoadViewportRequestIfValid(viewportSurface)

        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(
            context.coordinator,
            action: #selector(QuarryViewportPilot.quarryPerformViewportPullToRefresh(_:)),
            for: .valueChanged
        )
        refreshControl.tintColor = .black
        viewportSurface.scrollView.refreshControl = refreshControl

        return viewportSurface
    }

    func updateUIView(_ viewportSurface: WKWebView, context: Context) {}

    func makeCoordinator() -> QuarryViewportPilot {
        QuarryViewportPilot(self)
    }

    func quarryReloadViewportPage(_ viewportSurface: WKWebView) {
        viewportSurface.reload()
    }

    private func quarryBuildViewportKitConfiguration() -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        let prefs = WKWebpagePreferences()
        prefs.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = prefs
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.allowsAirPlayForMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        return configuration
    }

    private func quarryApplyViewport(_ viewportSurface: WKWebView, coordinator: QuarryViewportPilot) {
        viewportSurface.navigationDelegate = coordinator
        viewportSurface.customUserAgent = viewportAgentToken
        viewportSurface.allowsBackForwardNavigationGestures = true
        viewportSurface.scrollView.showsHorizontalScrollIndicator = false
    }

    private func quarryLoadViewportRequestIfValid(_ viewportSurface: WKWebView) {
        guard let url = URL(string: url) else { return }
        viewportSurface.load(URLRequest(url: url))
    }
}

final class QuarryViewportPilot: NSObject, WKNavigationDelegate {
    let viewportBridge: QuarryViewportBridge

    init(_ container: QuarryViewportBridge) {
        self.viewportBridge = container
    }

    @objc func quarryPerformViewportPullToRefresh(_ sender: UIRefreshControl) {
        if let viewportSurface = sender.quarryFirstSuperview(matching: WKWebView.self) {
            viewportBridge.quarryReloadViewportPage(viewportSurface)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            sender.endRefreshing()
        }
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        navigationAction.request.url.map(quarryNoteViewportDestinationIfNeeded)
        decisionHandler(quarryViewportNavigationPolicy(navigationAction))
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        QuarryStoreScoreBroker.shared.quarryRequestInAppReviewAfterEligibilityDelay()
    }

    private func quarryNoteViewportDestinationIfNeeded(_ url: URL) {
        quarryPersistViewportNavigationURLSnapshot()
    }

    private func quarryPersistViewportNavigationURLSnapshot() {
        QuarryPrefsRegistry.shared.text = viewportBridge.viewModel.isConsentVisible ? "" : viewportBridge.url
    }

    private func quarryViewportNavigationPolicy(_ navigationAction: WKNavigationAction) -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url, let scheme = url.scheme else {
            return .allow
        }

        let externalSchemes = [
            HearthGlyphLane.fromBytes(HearthMarkEta.schemeTel),
            HearthGlyphLane.fromBytes(HearthMarkEta.schemeMailto),
            HearthGlyphLane.fromBytes(HearthMarkEta.schemeTg),
            HearthGlyphLane.fromBytes(HearthMarkEta.schemePhonepe),
            HearthGlyphLane.fromBytes(HearthMarkEta.schemePaytmmp)
        ]
        if externalSchemes.contains(scheme) {
            UIApplication.shared.open(url)
            return .cancel
        }
        return .allow
    }
}

private func quarryMakeViewportUserAgentString() -> String {
    let device = UIDevice.current
    let osVersion = device.systemVersion.replacingOccurrences(of: ".", with: "_")

    return """
    Mozilla/5.0 (\(device.model); CPU \(device.model) OS \(osVersion) like Mac OS X) \
    AppleWebKit/605.1.15 (KHTML, like Gecko) Version/\(device.systemVersion) Mobile/15E148 Safari/604.1
    """
}

extension UIView {
    func quarryFirstSuperview<T: UIView>(matching type: T.Type) -> T? {
        if let view = self as? T {
            return view
        }
        return superview?.quarryFirstSuperview(matching: type)
    }
}
