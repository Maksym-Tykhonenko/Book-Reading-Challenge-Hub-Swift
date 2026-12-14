import UIKit
import WebKit

final class NativeProductScreen: UIViewController, WKNavigationDelegate, WKUIDelegate {
    // MARK: - State / Стан
    private let product: URL
    private var reportedAppearance = false
    private var mainWebView: WKWebView!
    private var popups: [WKWebView] = []
    private var pendingPopups = Set<ObjectIdentifier>()
    private var popupParents: [ObjectIdentifier: ObjectIdentifier] = [:]
    private var decisions: [ObjectIdentifier: [UUID: (WKNavigationActionPolicy) -> Void]] = [:]
    private var activeWebView: WKWebView { popups.last ?? mainWebView }
    private var isInitialLoading = true
    private var initialLoadingTimeout: DispatchWorkItem?
    private var loadingTimeout: DispatchWorkItem?
    private var redirectIdleTimeout: DispatchWorkItem?
    private var externalAppOpened = false
    private var closing = false
    private let container = UIView()
    private let initialOverlay = UIView()
    private let loadingOverlay = UIView()
    private let background = UIColor(red: 25/255, green: 29/255, blue: 36/255, alpha: 1)
    private let accent = UIColor(red: 64/255, green: 184/255, blue: 255/255, alpha: 1)
    // MARK: - Initialization / Отримання готового URL від NativeNavigator
    init(url: URL) {
        self.product = url
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is unsupported") }
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        mainWebView = makeWebView(Self.makeConfiguration())
        setupOverlay(loadingOverlay, initial: false)
        setupOverlay(initialOverlay, initial: true)
        loadingOverlay.isHidden = true
        initialLoadingTimeout = schedule(20) { [weak self] in self?.finishInitialLoading() }
        NotificationCenter.default.addObserver(self, selector: #selector(appActive), name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(loadPendingPush), name: NativeNavigator.pushLinkReadyNotification, object: nil)
        loadProduct(NativeNavigator.shared.takePushURL(for: product) ?? product)
    }

    static func makeConfiguration() -> WKWebViewConfiguration {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.applicationNameForUserAgent = "FestivalApp/1.0"
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        return config
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        reportAppearance()
        loadPendingPush()
    }

    func reportAppearance() {
        guard !reportedAppearance else { return }
        reportedAppearance = true
        NativeNavigator.shared.webViewDidAppear()
    }

    @objc private func loadPendingPush() {
        guard viewIfLoaded?.window != nil, !closing,
              let url = NativeNavigator.shared.takePushURL(for: product) else { return }
        while let popup = popups.last { closePopup(popup) }
        loadProduct(url)
    }

    // MARK: - Load Product / Завантаження готового посилання
    private func loadProduct(_ url: URL) {
        guard url.scheme?.lowercased() == "https", url.host != nil else {
            finishInitialLoading()
            hideLoading()
            let alert = UIAlertController(title: "Invalid URL", message: "An HTTPS address is required.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            DispatchQueue.main.async { [weak self] in self?.present(alert, animated: true) }
            return
        }
        #if DEBUG
        print("My product Url ==> \(url.absoluteString)")
        #endif
        mainWebView.load(URLRequest(url: url))
    }
    // MARK: - UI / Інтерфейс
    private func pin(_ child: UIView, to parent: UIView) {
        child.translatesAutoresizingMaskIntoConstraints = false
        parent.addSubview(child)
        NSLayoutConstraint.activate([child.topAnchor.constraint(equalTo: parent.topAnchor), child.bottomAnchor.constraint(equalTo: parent.bottomAnchor), child.leadingAnchor.constraint(equalTo: parent.leadingAnchor), child.trailingAnchor.constraint(equalTo: parent.trailingAnchor)])
    }
    private func setupUI() {
        view.backgroundColor = background
        let bar = UIStackView(arrangedSubviews: [button("chevron.left", #selector(goBackBtn)), button("arrow.clockwise", #selector(reloadPageBtn))])
      bar.distribution = .equalSpacing
        for item in [container, bar] { item.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(item) }
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([container.topAnchor.constraint(equalTo: safe.topAnchor), container.leadingAnchor.constraint(equalTo: safe.leadingAnchor), container.trailingAnchor.constraint(equalTo: safe.trailingAnchor), container.bottomAnchor.constraint(equalTo: bar.topAnchor), bar.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 24), bar.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -24), bar.bottomAnchor.constraint(equalTo: safe.bottomAnchor), bar.heightAnchor.constraint(equalToConstant: 44)])
    }
    private func button(_ icon: String, _ action: Selector) -> UIButton {
        let b = UIButton(type: .system); b.tintColor = .white
        b.setImage(UIImage(systemName: icon), for: .normal); b.addTarget(self, action: action, for: .touchUpInside); return b
    }
    private func setupOverlay(_ overlay: UIView, initial: Bool) {
        pin(overlay, to: container)
        overlay.backgroundColor = initial ? UIColor(red: 21/255, green: 26/255, blue: 35/255, alpha: 1) : background
        let spinner = UIActivityIndicatorView(style: .large); spinner.color = accent; spinner.startAnimating()
        let stack = UIStackView(arrangedSubviews: [spinner]); stack.axis = .vertical; stack.alignment = .center; stack.spacing = 12
        if initial {
            let title = UILabel(); title.text = "Finding the best offers for you"; title.font = .boldSystemFont(ofSize: 22); title.textColor = .white; title.numberOfLines = 0; title.textAlignment = .center
            let subtitle = UILabel(); subtitle.text = "Please wait while we prepare your experience..."; subtitle.font = .systemFont(ofSize: 15); subtitle.textColor = UIColor(red: 169/255, green: 180/255, blue: 196/255, alpha: 1); subtitle.numberOfLines = 0; subtitle.textAlignment = .center
            stack.addArrangedSubview(title); stack.addArrangedSubview(subtitle); stack.setCustomSpacing(28, after: spinner)
        }
        stack.translatesAutoresizingMaskIntoConstraints = false; overlay.addSubview(stack)
        NSLayoutConstraint.activate([stack.centerYAnchor.constraint(equalTo: overlay.centerYAnchor), stack.leadingAnchor.constraint(equalTo: overlay.leadingAnchor, constant: 30), stack.trailingAnchor.constraint(equalTo: overlay.trailingAnchor, constant: -30)])
    }
    // MARK: - WebKit / Реальні дочірні вікна, без повторного load для POST
    private func makeWebView(_ config: WKWebViewConfiguration) -> WKWebView {
        let w = WKWebView(frame: .zero, configuration: config)
        w.customUserAgent = NativeNavigator.shared.userAgent
        w.navigationDelegate = self; w.uiDelegate = self; w.allowsBackForwardNavigationGestures = true
        w.scrollView.contentInsetAdjustmentBehavior = .never
        w.isOpaque = false; w.backgroundColor = .black; w.scrollView.backgroundColor = .black
        #if DEBUG
        if #available(iOS 16.4, *) { w.isInspectable = true }
        #endif
        pin(w, to: container); return w
    }
    private func alive(_ w: WKWebView) -> Bool { !closing && (w === mainWebView || popups.contains { $0 === w }) }
    private func internalURL(_ url: URL, _ w: WKWebView) -> Bool {
        let s = url.scheme?.lowercased() ?? ""
        return ["", "http", "https", "about", "blob", "data", "javascript", "file", "filesystem", "applewebdata", "ws", "wss"].contains(s) || WKWebView.handlesURLScheme(s) || w.configuration.urlSchemeHandler(forURLScheme: s) != nil
    }
  func webView(
      _ w: WKWebView,
      createWebViewWith configuration: WKWebViewConfiguration,
      for action: WKNavigationAction,
      windowFeatures: WKWindowFeatures
  ) -> WKWebView? {

      guard alive(w),
            action.targetFrame == nil
      else {
          return nil
      }

      // External URL schemes
      if let url = action.request.url,
         !internalURL(url, w) {

          openExternal(
              url,
              from: w,
              close: false
          )

          return nil
      }

      // Create native popup
      let popup = makeWebView(configuration)

      popups.append(popup)

      pendingPopups.insert(
          ObjectIdentifier(popup)
      )

      popupParents[ObjectIdentifier(popup)] =
          ObjectIdentifier(w)

      hideLoading()

      if isInitialLoading {
          container.bringSubviewToFront(initialOverlay)
      }

      return popup
  }
    func webViewDidClose(_ w: WKWebView) { closePopup(w) }
    private func closePopup(_ w: WKWebView) {
        guard popups.contains(where: { $0 === w }) else { return }
        let root = ObjectIdentifier(w)
        for popup in Array(popups.reversed()) {
            let id = ObjectIdentifier(popup); var ancestor: ObjectIdentifier? = id
            while let a = ancestor, a != root { ancestor = popupParents[a] }
            guard ancestor == root else { continue }
            cancelDecisions(popup); pendingPopups.remove(id); popupParents.removeValue(forKey: id)
            popup.navigationDelegate = nil; popup.uiDelegate = nil; popup.stopLoading(); popup.removeFromSuperview(); popups.removeAll { $0 === popup }
        }
        hideLoading()
    }
    // MARK: - Navigation policy / Рішення WebKit викликаємо лише один раз
    private func cancelDecisions(_ w: WKWebView) {
        let callbacks = decisions.removeValue(forKey: ObjectIdentifier(w)) ?? [:]
        for callback in callbacks.values { callback(.cancel) }
    }
  func webView(
      _ w: WKWebView,
      decidePolicyFor action: WKNavigationAction,
      decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
      guard alive(w),
            let url = action.request.url
      else {
          decisionHandler(.cancel)
          return
      }

      let id = ObjectIdentifier(w)
      let scheme = url.scheme?.lowercased() ?? ""
      let mainFrame = action.targetFrame?.isMainFrame == true
      let first = mainFrame && pendingPopups.contains(id)

    // External URL schemes
    if !internalURL(url, w) {

        // New window: handled by createWebViewWith
        if action.targetFrame == nil {
            decisionHandler(.allow)
            return
        }

        decisionHandler(.cancel)

        openExternal(url, from: w, close: first)

        return
    }

      if first && ["http", "https"].contains(scheme) {
          pendingPopups.remove(id)
      }

      // Preserve POST requests
      guard action.request.httpMethod?.uppercased() == "GET" else {
          decisionHandler(.allow)
          return
      }

      let initialPopup = first &&
          ![
              WKNavigationType.reload,
              .backForward,
              .formResubmitted
          ].contains(action.navigationType)

      // Universal Links
      if mainFrame &&
          scheme == "https" &&
          (action.navigationType == .linkActivated || initialPopup) {

          let token = UUID()
          decisions[id, default: [:]][token] = decisionHandler

          UIApplication.shared.open(
              url,
              options: [.universalLinksOnly: true]
          ) { [weak self, weak w] success in

              DispatchQueue.main.async {
                  guard let self = self,
                        let callback = self.decisions[id]?
                          .removeValue(forKey: token)
                  else {
                      return
                  }

                  guard let w = w,
                        self.alive(w)
                  else {
                      callback(.cancel)
                      return
                  }

                  callback(success ? .cancel : .allow)

                  if success {
                      self.externalAppOpened = true
                      self.closePopup(w)
                      self.hideLoading()
                  }
              }
          }

          return
      }

      decisionHandler(.allow)
  }
  private func openExternal(
      _ url: URL,
      from w: WKWebView,
      close: Bool
  ) {
      guard let scheme = url.scheme?.lowercased(),
            !scheme.isEmpty,
            !internalURL(url, w)
      else {
          return
      }

      UIApplication.shared.open(
          url,
          options: [:]
      ) { [weak self, weak w] success in

          DispatchQueue.main.async {
              guard let self = self,
                    let w = w,
                    self.alive(w)
              else {
                  return
              }

              self.externalAppOpened = success
              self.hideLoading()

              if close {
                  self.closePopup(w)
              }

              if !success {
                  self.showUnavailable()
              }

              #if DEBUG
              print("External scheme ==> \(scheme)")
              print("External app opened ==> \(success)")
              #endif
          }
      }
  }
    private func showUnavailable() {
        guard presentedViewController == nil, !closing else { return }
        let alert = UIAlertController(title: "App not installed", message: "There is no application installed to open this link.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default)); present(alert, animated: true)
    }
  
  // MARK: - JavaScript Dialogs

  private func canPresentJavaScriptDialog(
      from webView: WKWebView
  ) -> Bool {
      return alive(webView)
          && webView === activeWebView
          && viewIfLoaded?.window != nil
          && presentedViewController == nil
  }

  // JavaScript alert()
  func webView(
      _ webView: WKWebView,
      runJavaScriptAlertPanelWithMessage message: String,
      initiatedByFrame frame: WKFrameInfo,
      completionHandler: @escaping () -> Void
  ) {
      guard canPresentJavaScriptDialog(from: webView) else {
          completionHandler()
          return
      }

      let alert = UIAlertController(
          title: frame.securityOrigin.host,
          message: message,
          preferredStyle: .alert
      )

      alert.addAction(
          UIAlertAction(title: "OK", style: .default) { _ in
              completionHandler()
          }
      )

      present(alert, animated: true)
  }

  // JavaScript confirm()
  func webView(
      _ webView: WKWebView,
      runJavaScriptConfirmPanelWithMessage message: String,
      initiatedByFrame frame: WKFrameInfo,
      completionHandler: @escaping (Bool) -> Void
  ) {
      guard canPresentJavaScriptDialog(from: webView) else {
          completionHandler(false)
          return
      }

      let alert = UIAlertController(
          title: frame.securityOrigin.host,
          message: message,
          preferredStyle: .alert
      )

      alert.addAction(
          UIAlertAction(title: "Cancel", style: .cancel) { _ in
              completionHandler(false)
          }
      )

      alert.addAction(
          UIAlertAction(title: "OK", style: .default) { _ in
              completionHandler(true)
          }
      )

      present(alert, animated: true)
  }

  // JavaScript prompt()
  func webView(
      _ webView: WKWebView,
      runJavaScriptTextInputPanelWithPrompt prompt: String,
      defaultText: String?,
      initiatedByFrame frame: WKFrameInfo,
      completionHandler: @escaping (String?) -> Void
  ) {
      guard canPresentJavaScriptDialog(from: webView) else {
          completionHandler(nil)
          return
      }

      let alert = UIAlertController(
          title: frame.securityOrigin.host,
          message: prompt,
          preferredStyle: .alert
      )

      alert.addTextField { textField in
          textField.text = defaultText
      }

      alert.addAction(
          UIAlertAction(title: "Cancel", style: .cancel) { _ in
              completionHandler(nil)
          }
      )

      alert.addAction(
          UIAlertAction(title: "OK", style: .default) { [weak alert] _ in
              completionHandler(
                  alert?.textFields?.first?.text ?? ""
              )
          }
      )

      present(alert, animated: true)
  }
  
    // MARK: - Back / Reload
    @objc private func goBackBtn() { if activeWebView.canGoBack { activeWebView.goBack() } else if let popup = popups.last { closePopup(popup) } }
    @objc private func reloadPageBtn() { activeWebView.reload() }
    @objc private func closeScreen() {
        closing = true; initialLoadingTimeout?.cancel(); loadingTimeout?.cancel(); redirectIdleTimeout?.cancel()
        while let popup = popups.last { closePopup(popup) }; cancelDecisions(mainWebView); mainWebView.stopLoading(); dismiss(animated: true)
    }
    @objc private func appActive() { if externalAppOpened { externalAppOpened = false; hideLoading() } }
    // MARK: - Loading / 20, 10, 1.5 секунд
    private func schedule(_ seconds: Double, _ block: @escaping () -> Void) -> DispatchWorkItem { let item = DispatchWorkItem(block: block); DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item); return item }
    private func finishInitialLoading() { isInitialLoading = false; initialLoadingTimeout?.cancel(); redirectIdleTimeout?.cancel(); initialOverlay.isHidden = true }
    private func hideLoading() { loadingTimeout?.cancel(); loadingOverlay.isHidden = true }
    func webView(_ w: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        guard alive(w), w === activeWebView else { return }; redirectIdleTimeout?.cancel(); loadingTimeout?.cancel()
        guard !externalAppOpened else { hideLoading(); return }
        if isInitialLoading { container.bringSubviewToFront(initialOverlay) } else { loadingOverlay.isHidden = false; container.bringSubviewToFront(loadingOverlay) }
        loadingTimeout = schedule(10) { [weak self] in self?.hideLoading() }
    }
    func webView(_ w: WKWebView, didCommit navigation: WKNavigation!) { pendingPopups.remove(ObjectIdentifier(w)) }
    func webView(_ w: WKWebView, didFinish navigation: WKNavigation!) {
        guard alive(w), w === activeWebView else { return }; hideLoading()
        if isInitialLoading, let scheme = w.url?.scheme, ["http", "https"].contains(scheme) { redirectIdleTimeout?.cancel(); redirectIdleTimeout = schedule(1.5) { [weak self] in self?.finishInitialLoading() } }
    }
    func webView(_ w: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { handleError(w, error) }
    func webView(_ w: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { handleError(w, error) }
    private func handleError(_ w: WKWebView, _ error: Error) {
        let e = error as NSError
        if (e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled) || (e.domain == "WebKitErrorDomain" && e.code == 102) { return }
        if w !== mainWebView { closePopup(w) }; hideLoading()
    }
    func webViewWebContentProcessDidTerminate(_ w: WKWebView) { if w === mainWebView { hideLoading(); w.reload() } else { closePopup(w) } }
    @available(iOS 15.0, *)
    func webView(_ w: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping (WKPermissionDecision) -> Void) { decisionHandler(.prompt) }
}

