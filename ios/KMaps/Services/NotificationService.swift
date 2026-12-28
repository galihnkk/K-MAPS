import Foundation
import UserNotifications

/// Identifier notifikasi navigasi. ID tetap agar notifikasi baru menggantikan yang lama.
enum NotificationIds {
    static let turn = "nav-turn"
    static let overspeed = "nav-overspeed"
    static let offRoute = "nav-offroute"
    static let arrival = "nav-arrive"
    static let headingBack = "nav-headingback"
    static let reroute = "nav-reroute"
    static let start = "nav-start"
    static let test = "nav-test"
}

/// Notifikasi lokal belokan K-Maps (5 gaya: Ringkas, Panah Besar, Jarak Besar, Lengkap, Klasik).
/// Notifikasi ini diteruskan Huawei Health ke Huawei Watch GT 5.
final class NotificationService: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationService()

    static let turnId = NotificationIds.turn
    static let overspeedId = NotificationIds.overspeed
    static let offRouteId = NotificationIds.offRoute
    static let testId = NotificationIds.test

    /// Dipanggil saat pengguna mengetuk notifikasi K-Maps (mis. untuk melanjutkan tampilan navigasi).
    var onNotificationTap: ((String) -> Void)? {
        didSet {
            guard let handler = onNotificationTap, let pending = pendingTapId else { return }
            pendingTapId = nil
            DispatchQueue.main.async { handler(pending) }
        }
    }

    private var pendingTapId: String?
    private var autoDismissWork: [String: DispatchWorkItem] = [:]
    private var testSampleIndex = 0

    /// Indeks sampel uji berikutnya (dipakai UI untuk menampilkan contoh yang akan dikirim).
    var nextTestIndex: Int { testSampleIndex }

    private override init() {
        super.init()
        configure()
    }

    /// Pasang delegate sedini mungkin (dipanggil juga dari `didFinishLaunching`).
    func configure() {
        UNUserNotificationCenter.current().delegate = self
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                continuation.resume(returning: settings.authorizationStatus)
            }
        }
    }

    /// Mengirim notifikasi lokal segera (trigger 0,1 dtk agar tetap dijadwalkan sistem bila app segera disuspend).
    /// `autoDismissSeconds` > 0 menjadwalkan penghapusan notifikasi dari Pusat Notifikasi setelah N detik
    /// (berjalan selama aplikasi hidup di latar belakang saat navigasi).
    func notify(title: String, body: String, id: String, sound: Bool = true, autoDismissSeconds: Int = 0) {
        autoDismissWork[id]?.cancel()
        autoDismissWork[id] = nil

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = sound ? .default : nil
        content.threadIdentifier = "kmaps-nav"
        content.categoryIdentifier = "NAV"
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                print("[NotificationService] gagal menambah notifikasi: \(error.localizedDescription)")
            }
        }

        if autoDismissSeconds > 0 {
            scheduleAutoDismiss(id: id, after: autoDismissSeconds)
        }
    }

    /// Notifikasi belokan untuk layar jam: satu ID tetap sehingga notifikasi baru selalu menggantikan yang lama.
    func notifyTurn(title: String, body: String, autoDismissSeconds: Int) {
        notify(title: title, body: body, id: NotificationIds.turn, autoDismissSeconds: autoDismissSeconds)
    }

    /// Hapus satu notifikasi lebih awal (mis. saat navigasi dihentikan).
    func cancel(id: String) {
        autoDismissWork[id]?.cancel()
        autoDismissWork[id] = nil
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        center.removeDeliveredNotifications(withIdentifiers: [id])
    }

    /// Batalkan notifikasi navigasi yang masih berjalan. `keeping` dipakai agar notifikasi
    /// `Tiba di Tujuan`/`Kembali ke Titik Awal` yang baru dijadwalkan tidak ikut terhapus.
    func cancelNavigationNotifications(keeping keepIds: Set<String> = []) {
        let ids = [
            NotificationIds.turn, NotificationIds.overspeed, NotificationIds.offRoute,
            NotificationIds.reroute, NotificationIds.headingBack, NotificationIds.start,
            NotificationIds.arrival
        ].filter { !keepIds.contains($0) }
        for id in ids {
            autoDismissWork[id]?.cancel()
            autoDismissWork[id] = nil
        }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    /// Hapus semua notifikasi K-Maps (dipakai saat aplikasi ditutup paksa dari app switcher).
    func clearAllNotifications() {
        for (_, work) in autoDismissWork { work.cancel() }
        autoDismissWork.removeAll()
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    private func scheduleAutoDismiss(id: String, after seconds: Int) {
        let work = DispatchWorkItem { [weak self] in
            let center = UNUserNotificationCenter.current()
            center.removeDeliveredNotifications(withIdentifiers: [id])
            self?.autoDismissWork[id] = nil
        }
        autoDismissWork[id] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(seconds), execute: work)
    }

    /// Kirim satu contoh notifikasi belokan (sampel berputar: kiri, putar balik,
    /// bundaran, kanan, lurus) dengan gaya terpilih, lalu kembalikan sampel yang dipakai.
    @discardableResult
    func sendTurnTestNotification(autoDismissSeconds: Int, style: WatchNotificationStyle) -> WatchNotificationSample {
        let sample = TurnNotificationArt.samples[testSampleIndex % TurnNotificationArt.samples.count]
        testSampleIndex += 1
        let formatted = TurnNotificationArt.format(
            distance: sample.distance,
            kind: sample.kind,
            roadOrDetail: sample.road,
            style: style
        )
        notify(
            title: formatted.title,
            body: formatted.body,
            id: NotificationIds.test,
            autoDismissSeconds: autoDismissSeconds
        )
        return sample
    }

    // MARK: - UNUserNotificationCenterDelegate

    /// Tampilkan banner + suara juga saat aplikasi di depan.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
    }

    /// Pengguna mengetuk notifikasi K-Maps: lanjutkan tampilan navigasi, jangan mulai dari layar kosong.
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let id = response.notification.request.identifier
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if let handler = self.onNotificationTap {
                handler(id)
            } else {
                self.pendingTapId = id
            }
        }
        completionHandler()
    }
}
