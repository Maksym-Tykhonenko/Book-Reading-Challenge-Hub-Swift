import UIKit
import WebKit
import OneSignalFramework

final class NativeNavigator: NSObject, OSNotificationClickListener {
    static let shared = NativeNavigator()
    static let finalLinkReadyNotification = Notification.Name("NativeNavigator.finalLinkReady")
    static let routeRejectedNotification = Notification.Name("NativeNavigator.routeRejected")
    static let pushLinkReadyNotification = Notification.Name("NativeNavigator.pushLinkReady")

    private let baseUrl = "https://bright-port-pro.top/"
    private let id = "ece5d373"
    private let oneSignalAppId = "86425675-1941-41b5-aaf2-8ebd51df97c6"
    private let defaults = UserDefaults.standard
    private let oneIdWaiter = OneIdWaiter()
    private let baseLinkKey = "oneSignalBaseLink"
    private let pushSubscriptionKey = "push_subscribe"
    private let timestampStorageKey = "timeStampUserId"

    private var initialized = false
    private var started = false
    private var pushPermissionResolved = false
    private var pendingScreenScale: CGFloat?
    private var pendingDeepLink: (() -> Void)?
    private var pendingPushValue: String?
    private var pendingEvents: [Event] = []
    private(set) var userAgent: String?
    private(set) var routeApproved: Bool?
    private var userAgentProbe: WKWebView?
    private let routeTimeout: TimeInterval = 10

    private enum ProductParameter {
        static let oneSignalID = "jskdcbasjcjksac"
        static let timestamp = "jthrhg"
        static let push = "yhugh"
        static let idfv = "idfv"

        static let legacyOneSignalID = "onesignal_id"
        static let legacyTimestamp = "timestamp_user_id"
        static let legacyPush = "push"
    }

    private enum Event: String {
        case uniqueVisit = "uniq_visit"
        case pushSubscribe = "push_subscribe"
        case webViewOpen = "webview_open"
        case pushOpenWebView = "push_open_webview"
        case pushOpenBrowser = "push_open_browser"

        var oneTimeKey: String? {
            guard self == .uniqueVisit || self == .pushSubscribe else { return nil }
            return "sentEvent.\(rawValue)"
        }
    }
    private(set) var finalLink = ""
    var completeLink: Bool { !finalLink.isEmpty }

    private lazy var timeStampUserId: String = {
        if let stored = defaults.string(forKey: timestampStorageKey), !stored.isEmpty {
            return stored
        }
        let generated = "\(Int64(Date().timeIntervalSince1970 * 1000))-\(Int.random(in: 1_000_000...9_999_999))"
        defaults.set(generated, forKey: timestampStorageKey)
        return generated
    }()

    private override init() { super.init() }

    func initialize(launchOptions: [UIApplication.LaunchOptionsKey: Any]?) {
        guard !initialized, !oneSignalAppId.isEmpty else { return }
        initialized = true

        #if DEBUG
        OneSignal.Debug.setLogLevel(.LL_VERBOSE)
        #endif
        OneSignal.initialize(oneSignalAppId, withLaunchOptions: launchOptions)
        OneSignal.Notifications.addClickListener(self)
        requestPushPermission()
    }

    private func requestPushPermission() {
        if defaults.object(forKey: pushSubscriptionKey) == nil {
            defaults.set(defaults.bool(forKey: "responseToPushPermition"), forKey: pushSubscriptionKey)
        }
        OneSignal.Notifications.requestPermission({ [weak self] granted in
            DispatchQueue.main.async {
                guard let self else { return }
                self.defaults.set(granted, forKey: self.pushSubscriptionKey)
                #if DEBUG
                print("OneSignal notification permission granted: \(granted)")
                #endif
                self.pushPermissionResolved = true
                self.startRouteWhenReady()
            }
        }, fallbackToSettings: false)
    }

    func start(screenScale: CGFloat) {
        guard initialized, !started else { return }
        started = true
        pendingScreenScale = screenScale
        startRouteWhenReady()
    }

    private func startRouteWhenReady() {
        guard pushPermissionResolved, let screenScale = pendingScreenScale else { return }
        pendingScreenScale = nil
        resolveUserAgent(screenScale: screenScale)
    }

    private func resolveUserAgent(screenScale: CGFloat) {
        let probe = WKWebView(frame: .zero, configuration: NativeProductScreen.makeConfiguration())
        userAgentProbe = probe
        probe.evaluateJavaScript("navigator.userAgent") { [weak self] value, _ in
            guard let self, self.userAgentProbe != nil else { return }
            self.userAgentProbe = nil
            guard let webKitUserAgent = value as? String, !webKitUserAgent.isEmpty else {
                self.finishRouteCheck(approved: false)
                return
            }
            let userAgent = self.makeUserAgent(from: webKitUserAgent, screenScale: screenScale)
            self.userAgent = userAgent
            self.restoreRouteOrCheck(userAgent: userAgent)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + routeTimeout) { [weak self] in
            guard let self, self.userAgentProbe != nil else { return }
            self.userAgentProbe = nil
            self.finishRouteCheck(approved: false)
        }
    }

    private func makeUserAgent(from base: String, screenScale: CGFloat) -> String {
        let device = UIDevice.current
        let deviceType: String
        switch device.userInterfaceIdiom {
        case .phone: deviceType = "phone"
        case .pad: deviceType = "tablet"
        case .mac: deviceType = "desktop"
        default: deviceType = "unknown"
        }

        let scale = String(format: "%g", locale: Locale(identifier: "en_US_POSIX"), Double(screenScale))
        let language = (Locale.preferredLanguages.first ?? Locale.current.identifier)
            .replacingOccurrences(of: "_", with: "-")
        let fields = [
            "FBDV/\(hardwareModel())",
            "FBMD/\(device.model)",
            "FBSN/\(device.systemName)",
            "FBSV/\(device.systemVersion)",
            "FBSS/\(scale)",
            "FBID/\(deviceType)",
            "FBLC/\(language)"
        ]
        let ua = base.split(separator: " ")
            .filter { !$0.hasPrefix("Version/") && !$0.hasPrefix("Safari/") }
            .joined(separator: " ")
        return "\(ua) Version/\(device.systemVersion) Safari/604.1 [\(fields.joined(separator: ";"))]"
    }

    private func hardwareModel() -> String {
        #if targetEnvironment(simulator)
        if let model = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"], !model.isEmpty {
            return model
        }
        #endif
        var system = utsname()
        guard uname(&system) == 0 else { return UIDevice.current.model }
        return withUnsafeBytes(of: system.machine) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    private var routeDecisionKey: String? {
        productURL.map { "productRouteDecision.\($0.absoluteString)" }
    }

    private func restoreRouteOrCheck(userAgent: String) {
        if let key = routeDecisionKey, let approved = defaults.object(forKey: key) as? Bool {
            finishRouteCheck(approved: approved)
        } else if let savedLink = savedBaseLink() {
            rememberRouteDecision(true)
            finishRouteCheck(approved: true, restoredLink: savedLink)
        } else {
            checkRoute(userAgent: userAgent)
        }
    }

    private func rememberRouteDecision(_ approved: Bool) {
        guard let key = routeDecisionKey else { return }
        defaults.set(approved, forKey: key)
    }

    private func checkRoute(userAgent: String) {
        guard let productURL else {
            finishRouteCheck(approved: false)
            return
        }

        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = routeTimeout
        config.timeoutIntervalForResource = routeTimeout
        let session = URLSession(configuration: config, delegate: RouteCheckRedirectDelegate(), delegateQueue: nil)
        let request = makeGETRequest(url: productURL, userAgent: userAgent, timeout: routeTimeout)
        session.dataTask(with: request) { [weak self] data, response, error in
            let approved = error == nil && Self.acceptsRoute(
                status: (response as? HTTPURLResponse)?.statusCode,
                body: data ?? Data()
            )
            DispatchQueue.main.async { [weak self] in
                self?.rememberRouteDecision(approved)
                self?.finishRouteCheck(approved: approved)
            }
        }.resume()
        session.finishTasksAndInvalidate()
    }

    static func acceptsRoute(status: Int?, body: Data) -> Bool {
        guard status == 200 else { return false }
        let trimmed = String(data: body, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed?.caseInsensitiveCompare("error") != .orderedSame
    }

    private func finishRouteCheck(approved: Bool, restoredLink: URL? = nil) {
        routeApproved = approved
        guard approved else {
            pendingDeepLink = nil
            pendingPushValue = nil
            NotificationCenter.default.post(name: Self.routeRejectedNotification, object: self)
            flushEvents()
            return
        }

        let timestampUserID = timeStampUserId
        OneSignal.login(timestampUserID)
        OneSignal.User.addTag(key: "timestamp_user_id", value: timestampUserID)
        schedulePushSubscribeEvent()
        flushEvents()

        if let savedLink = restoredLink ?? savedBaseLink() {
            markLinkReady(savedLink)
        } else {
            oneIdWaiter.waitForOneSignalId { [weak self] id in
                guard let self, let link = self.buildProductURL(oneSignalId: id) else { return }
                self.defaults.set(link.absoluteString, forKey: self.baseLinkKey)
                self.markLinkReady(link)
            }
        }
    }

    private var productURL: URL? {
        guard let url = URL(string: baseUrl), url.scheme == "https",
              url.host != nil, !id.isEmpty else { return nil }
        return url.appendingPathComponent(id)
    }

    private func savedBaseLink() -> URL? {
        guard let stored = defaults.string(forKey: baseLinkKey),
              var components = URLComponents(string: stored),
              let expected = productURL,
              components.scheme == expected.scheme, components.host == expected.host,
              components.path == expected.path, components.port == expected.port,
              components.user == nil, components.password == nil,
              let items = components.queryItems,
              let storedTimestamp = defaults.string(forKey: timestampStorageKey), !storedTimestamp.isEmpty,
              items.contains(URLQueryItem(name: id, value: "1")),
              !items.contains(where: { [ProductParameter.push, ProductParameter.legacyPush].contains($0.name) })
        else { return nil }

        let renamedItems = items.map { item in
            switch item.name {
            case ProductParameter.legacyTimestamp:
                return URLQueryItem(name: ProductParameter.timestamp, value: item.value)
            case ProductParameter.legacyOneSignalID:
                return URLQueryItem(name: ProductParameter.oneSignalID, value: item.value)
            default:
                return item
            }
        }
        let timestampItems = renamedItems.filter { $0.name == ProductParameter.timestamp }
        let oneSignalItems = renamedItems.filter { $0.name == ProductParameter.oneSignalID }
        guard timestampItems == [URLQueryItem(name: ProductParameter.timestamp, value: storedTimestamp)],
              oneSignalItems.count == 1, let oneSignalID = oneSignalItems.first?.value, !oneSignalID.isEmpty
        else { return nil }

        let updatedItems = withCurrentIDFV(renamedItems)
        if updatedItems != items {
            components.queryItems = updatedItems
            guard let migratedURL = components.url else { return nil }
            defaults.set(migratedURL.absoluteString, forKey: baseLinkKey)
            return migratedURL
        }
        return components.url
    }

    private func buildProductURL(oneSignalId: String) -> URL? {
        guard let productURL,
              var components = URLComponents(url: productURL, resolvingAgainstBaseURL: false) else { return nil }
        components.queryItems = withCurrentIDFV([
            URLQueryItem(name: id, value: "1"),
            URLQueryItem(name: ProductParameter.oneSignalID, value: oneSignalId),
            URLQueryItem(name: ProductParameter.timestamp, value: timeStampUserId)
        ])
        return components.url
    }

    private func withCurrentIDFV(_ items: [URLQueryItem]) -> [URLQueryItem] {
        var updated = items.filter { $0.name != ProductParameter.idfv }
        if let idfv = UIDevice.current.identifierForVendor?.uuidString {
            updated.append(URLQueryItem(name: ProductParameter.idfv, value: idfv))
        }
        return updated
    }

    private func markLinkReady(_ url: URL) {
        finalLink = url.absoluteString
        let openDeepLink = pendingDeepLink
        pendingDeepLink = nil
        openDeepLink?()
        NotificationCenter.default.post(name: Self.finalLinkReadyNotification, object: self)
    }

    func onClick(event: OSNotificationClickEvent) {
        let value = event.notification.additionalData?["isPush"] as? String ?? "true"
        let opensBrowser = !(event.notification.launchURL ?? "").isEmpty
        let name: Event = opensBrowser ? .pushOpenBrowser : .pushOpenWebView

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.routeApproved != false { self.pendingPushValue = value }
            self.enqueueEvent(name)
            // OneSignal handles the original launch URL. Only an existing WebView can consume this update.
            NotificationCenter.default.post(name: Self.pushLinkReadyNotification, object: self)
        }
    }

    func webViewDidAppear() {
        enqueueEvent(.uniqueVisit)
        enqueueEvent(.webViewOpen)
    }

    private func schedulePushSubscribeEvent() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            guard let self, self.defaults.bool(forKey: self.pushSubscriptionKey) else { return }
            self.enqueueEvent(.pushSubscribe)
        }
    }

    private func enqueueEvent(_ event: Event) {
        pendingEvents.append(event)
        flushEvents()
    }

    private func flushEvents() {
        guard routeApproved != nil, let userAgent, !pendingEvents.isEmpty else { return }

        let events = pendingEvents
        pendingEvents.removeAll()
        guard let timestampUserID = defaults.string(forKey: timestampStorageKey),
              !timestampUserID.isEmpty else { return }
        for event in events {
            sendEvent(event, userAgent: userAgent, timestampUserID: timestampUserID)
        }
    }

    private func makeGETRequest(url: URL, userAgent: String, timeout: TimeInterval = 60) -> URLRequest {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        request.httpMethod = "GET"
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        return request
    }

    private func sendEvent(_ event: Event, userAgent: String, timestampUserID: String) {
        guard let productURL,
              var components = URLComponents(url: productURL, resolvingAgainstBaseURL: false) else { return }
        components.queryItems = [
            URLQueryItem(name: "utretg", value: event.rawValue),
            URLQueryItem(name: ProductParameter.timestamp, value: timestampUserID)
        ]
        guard let url = components.url else { return }
        let request = makeGETRequest(url: url, userAgent: userAgent)
        if let key = event.oneTimeKey,
           !recordFirstEventAttempt(key: key, timestampUserID: timestampUserID) { return }

        URLSession.shared.dataTask(with: request).resume()
    }

    private func recordFirstEventAttempt(key: String, timestampUserID: String) -> Bool {
        // Preserve markers saved by earlier versions after a successful response.
        guard defaults.string(forKey: key) != timestampUserID else { return false }

        let fileManager = FileManager.default
        do {
            let directory = try fileManager.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            ).appendingPathComponent("OneTimeEvents", isDirectory: true)
            let marker = directory.appendingPathComponent(key)
            if (try? String(contentsOf: marker, encoding: .utf8)) == timestampUserID {
                return false
            }

            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            // Record the attempt before sending so closing the app cannot cause another request.
            try Data(timestampUserID.utf8).write(to: marker, options: .atomic)
            return true
        } catch {
            #if DEBUG
            print("Could not persist one-time event: \(key)")
            #endif
            return false
        }
    }

    func takePushURL(for base: URL) -> URL? {
        guard routeApproved == true, let value = pendingPushValue,
              var components = URLComponents(url: base, resolvingAgainstBaseURL: false) else { return nil }
        let pushKeys = [ProductParameter.push, ProductParameter.legacyPush]
        var items = (components.queryItems ?? []).filter { !pushKeys.contains($0.name) }
        items.append(URLQueryItem(name: ProductParameter.push, value: value))
        components.queryItems = items
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let url = components.url else { return nil }
        pendingPushValue = nil
        return url
    }

    @discardableResult
    func handleURL(_ url: URL, from window: UIWindow?) -> Bool {
        guard url.scheme == "nativeproduct", url.host == "webview",
              routeApproved != false,
              let value = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "url" })?.value,
              let destination = URLComponents(string: value), destination.scheme == "https",
              let host = destination.host?.lowercased(), host == productURL?.host?.lowercased(),
              destination.user == nil, destination.password == nil,
              window?.rootViewController != nil else { return false }

        if !completeLink {
            pendingDeepLink = { [weak self, weak window] in
                _ = self?.handleURL(url, from: window)
            }
            return true
        }

        guard var presenter = window?.rootViewController,
              let identity = URLComponents(string: finalLink)?.queryItems else { return false }
        while let next = presenter.presentedViewController { presenter = next }
        guard !(presenter is NativeProductScreen) else { return true }

        let identityKeys = [ProductParameter.timestamp, ProductParameter.oneSignalID, ProductParameter.idfv]
        let replacedKeys = identityKeys + [
            ProductParameter.legacyTimestamp, ProductParameter.legacyOneSignalID,
            ProductParameter.push, ProductParameter.legacyPush
        ]
        var destinationWithIdentity = destination
        var items = (destination.queryItems ?? []).filter { !replacedKeys.contains($0.name) }
        items += identity.filter { identityKeys.contains($0.name) }
        destinationWithIdentity.queryItems = items
        guard let destinationURL = destinationWithIdentity.url else { return false }
        let screen = NativeProductScreen(url: destinationURL)
        screen.modalPresentationStyle = .fullScreen
        presenter.present(screen, animated: true)
        return true
    }
}

private final class RouteCheckRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}

private final class OneIdWaiter: NSObject, OSUserStateObserver {
    private var completion: ((String) -> Void)?

    func waitForOneSignalId(_ completion: @escaping (String) -> Void) {
        if let id = OneSignal.User.onesignalId, !id.isEmpty {
            completion(id)
            return
        }

        self.completion = completion
        OneSignal.User.addObserver(self)
        // The ID can become available between the first read and observer registration.
        finishIfReady()
    }

    func onUserStateDidChange(state: OSUserChangedState) {
        DispatchQueue.main.async { [weak self] in self?.finishIfReady() }
    }

    private func finishIfReady() {
        guard let completion, let id = OneSignal.User.onesignalId, !id.isEmpty else { return }
        self.completion = nil
        OneSignal.User.removeObserver(self)
        completion(id)
    }
}
