import SwiftUI
import UserNotifications

@main
struct BookReadingChallengeHubApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            RootView()
                .onOpenURL { url in
                    let window = UIApplication.shared.connectedScenes
                        .compactMap { $0 as? UIWindowScene }
                        .filter { $0.activationState != .background && $0.activationState != .unattached }
                        .flatMap(\.windows)
                        .first(where: \.isKeyWindow)
                    NativeNavigator.shared.handleURL(url, from: window)
                }
        }
    }
}

/// Presents reading/timer notifications as banners even while the app is in the
/// foreground (mirrors notifee's foregroundPresentationOptions on iOS).
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        NativeNavigator.shared.initialize(launchOptions: launchOptions)
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
