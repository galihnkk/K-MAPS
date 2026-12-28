import SwiftUI
import UIKit
import UserNotifications

/// Delegate UIKit untuk kebutuhan daur hidup yang tidak tercakup `scenePhase`:
/// memasang delegate notifikasi sedini mungkin, menyimpan sesi saat masuk latar belakang,
/// dan membersihkan notifikasi + sesi saat aplikasi ditutup paksa dari app switcher.
final class KMapsAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        NotificationService.shared.configure()
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        MainActor.assumeIsolated {
            AppModel.shared.onEnterBackground()
        }
    }

    func applicationWillTerminate(_ application: UIApplication) {
        // Hapus notifikasi lebih dulu (sinkron) sebelum proses berakhir.
        NotificationService.shared.clearAllNotifications()
        MainActor.assumeIsolated {
            AppModel.shared.handleForceQuit()
        }
    }
}

@main
struct KMapsApp: App {
    @UIApplicationDelegateAdaptor(KMapsAppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
        }
    }
}
