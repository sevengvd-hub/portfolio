import UIKit
import WebKit

/// Full-screen host for the bundled ROGUE PROTOCOL page.
/// The game, menus, touch controls, and simulated rewarded videos live in that page.
final class GameViewController: UIViewController, WKNavigationDelegate {
    private var webView: WKWebView?

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation { .landscapeRight }

    override func loadView() {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let preferences = WKWebpagePreferences()
        preferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = preferences

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.027, green: 0.043, blue: 0.071, alpha: 1)
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.backgroundColor = webView.backgroundColor
        self.webView = webView
        view = webView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.027, green: 0.043, blue: 0.071, alpha: 1)
        loadBundledGame()
    }

    private func loadBundledGame() {
        guard
            let page = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "game"),
            let webView
        else {
            showMessage("Le jeu embarqué est introuvable dans l’application.")
            return
        }
        webView.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
    }

    private func showMessage(_ text: String) {
        let label = UILabel()
        label.text = text
        label.textColor = .white
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        let host = UIView()
        host.backgroundColor = UIColor(red: 0.027, green: 0.043, blue: 0.071, alpha: 1)
        host.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: host.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(equalTo: host.trailingAnchor, constant: -24),
            label.centerYAnchor.constraint(equalTo: host.centerYAnchor)
        ])
        view = host
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        showMessage(error.localizedDescription)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showMessage(error.localizedDescription)
    }
}
