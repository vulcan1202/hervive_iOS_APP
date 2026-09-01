//
//  NotificationService.swift
//  Hervive_APP
//

import Foundation
import Combine
import UserNotifications
import UIKit

public enum NotificationNavTarget {
    case appointments
    case finance
}

@MainActor
public final class NotificationService: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    public static let shared = NotificationService()
    
    @Published public var notifications: [AdminNotification] = []
    @Published public var unreadCount: Int = 0
    @Published public var isLoading: Bool = false
    @Published public var isAuthorized: Bool = false
    @Published public var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published public var navigateTarget: NotificationNavTarget? = nil
    
    @Published public var deviceToken: String? {
        didSet {
            if let token = deviceToken {
                UserDefaults.standard.set(token, forKey: "hervive_apns_device_token")
            }
        }
    }
    
    private var probeTimer: Timer?
    private var lastProbeETag: String?
    
    // 記錄已向 iOS 系統發送過推播的通知 ID，避免重複推送
    private let pushedIdsKey = "hervive_pushed_notification_ids"
    private var pushedNotificationIds: Set<String> {
        get {
            let list = UserDefaults.standard.stringArray(forKey: pushedIdsKey) ?? []
            return Set(list)
        }
        set {
            // 保留最新的 300 筆防止記憶體過度膨脹
            let array = Array(newValue.suffix(300))
            UserDefaults.standard.set(array, forKey: pushedIdsKey)
        }
    }
    
    private override init() {
        super.init()
        self.deviceToken = UserDefaults.standard.string(forKey: "hervive_apns_device_token")
    }
    
    /// 初始化 iOS 系統推播設定與代理人
    public func setupNotifications() {
        UNUserNotificationCenter.current().delegate = self
        requestAuthorization()
        checkAuthorizationStatus()
    }
    
    /// 檢查系統通知授權狀態
    public func checkAuthorizationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            Task { @MainActor in
                self.authorizationStatus = settings.authorizationStatus
                self.isAuthorized = (settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional)
            }
        }
    }
    
    /// 請求 iOS 原生通知權限 (橫幅、聲音、角標)
    public func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            Task { @MainActor in
                self.isAuthorized = granted
                self.checkAuthorizationStatus()
                if granted {
                    print("✅ iOS 系統推播權限已授權成功")
                    UIApplication.shared.registerForRemoteNotifications()
                } else if let error = error {
                    print("⚠️ iOS 系統推播授權失敗:", error.localizedDescription)
                }
            }
        }
    }
    
    /// 發送本機即時測試推播 (驗證橫幅、聲音、角標)
    public func sendLocalTestPush() {
        let content = UNMutableNotificationContent()
        content.title = "赫琟美學 · 測試推播"
        content.body = "恭喜！手機本機通知功能運作正常！橫幅與提示音均已成功觸發。"
        content.sound = .default
        content.badge = 1
        content.userInfo = ["type": "test_push", "notification_id": "test-\(Date().timeIntervalSince1970)"]
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1.0, repeats: false)
        let request = UNNotificationRequest(identifier: "local_test_\(UUID().uuidString)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { err in
            if let err = err {
                print("❌ 測試推播失敗:", err.localizedDescription)
            }
        }
    }
    
    /// 請求雲端 Apple APNs 伺服器發送遠端測試推播
    public func requestRemoteAPNsTestPush() async -> Bool {
        do {
            let _: APIStandardResponse<[String: Bool]>? = try await APIService.shared.request(
                path: "/api/admin/test-push",
                method: "POST"
            )
            return true
        } catch {
            print("❌ 請求 APNs 測試推播失敗:", error.localizedDescription)
            return false
        }
    }
    
    /// 啟動輕量探針輪詢 (監聽雲端新預約通知)
    public func startPolling() {
        stopPolling()
        setupNotifications()
        Task {
            await fetchNotifications(triggerSystemPush: false) // 首次載入歷史記錄不重複響鈴
        }
        probeTimer = Timer.scheduledTimer(withTimeInterval: 15.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.checkProbe()
            }
        }
    }
    
    public func stopPolling() {
        probeTimer?.invalidate()
        probeTimer = nil
    }
    
    /// 輕量探針檢查 (GET /api/admin/notifications/check-probe)
    public func checkProbe() async {
        guard AuthService.shared.isAuthenticated else { return }
        
        var headers: [String: String] = [:]
        if let etag = lastProbeETag {
            headers["If-None-Match"] = etag
        }
        
        do {
            let res: APIStandardResponse<NotificationProbeResponse> = try await APIService.shared.request(
                path: "/api/admin/notifications/check-probe",
                customHeaders: headers
            )
            
            if res.data?.has_new == true {
                await fetchNotifications(triggerSystemPush: true)
            }
        } catch {
            // ETag 304 或無新通知為正常現象
        }
    }
    
    /// 讀取所有通知列表，並針對全新未推播的通知調度 iOS 原生手機推播
    public func fetchNotifications(triggerSystemPush: Bool = true) async {
        guard AuthService.shared.isAuthenticated else { return }
        self.isLoading = true
        defer { self.isLoading = false }
        
        do {
            let res: APIStandardResponse<[AdminNotification]> = try await APIService.shared.request(
                path: "/api/admin/notifications"
            )
            if let list = res.data {
                self.notifications = list
                self.unreadCount = list.filter { !$0.read }.count
                
                // 更新應用程式圖示角標
                updateApplicationBadge(count: self.unreadCount)
                
                // 如果需要觸發系統推播，找出尚未在手機彈出過的全新未讀通知
                if triggerSystemPush {
                    var currentPushed = self.pushedNotificationIds
                    var hasNewPush = false
                    
                    for notif in list where !notif.read && !currentPushed.contains(notif.id) {
                        dispatchLocalSystemPush(for: notif)
                        currentPushed.insert(notif.id)
                        hasNewPush = true
                    }
                    
                    if hasNewPush {
                        self.pushedNotificationIds = currentPushed
                    }
                } else {
                    // 首次載入時，將既有的歷史通知 ID 標記入快取，避免日後冷啟動時爆量重複推播
                    var currentPushed = self.pushedNotificationIds
                    for notif in list {
                        currentPushed.insert(notif.id)
                    }
                    self.pushedNotificationIds = currentPushed
                }
            }
        } catch {
            print("Fetch notifications failed:", error.localizedDescription)
        }
    }
    
    /// 發送 iOS 手機系統層級原生推播通知 (UNUserNotificationCenter)
    private func dispatchLocalSystemPush(for notif: AdminNotification) {
        let content = UNMutableNotificationContent()
        content.title = notif.title.isEmpty ? "赫琟美學 · 預約提醒" : notif.title
        content.body = notif.message
        content.sound = .default
        content.badge = NSNumber(value: self.unreadCount)
        content.userInfo = [
            "notification_id": notif.id,
            "type": notif.type,
            "link": notif.link ?? ""
        ]
        
        // 立即發送 (0.1 秒極速排程)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "hervive_push_\(notif.id)",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("⚠️ iOS 系統推播發送失敗:", error.localizedDescription)
            } else {
                print("🔔 已成功觸發 iOS 手機系統推播: \(notif.title)")
            }
        }
    }
    
    /// 🌟 iOS 本地精準排程：當預約時間到達時自動跳出「預約時間已到請店家點收」通知
    public func scheduleAppointmentDueReminders(appointments: [Appointment]) {
        let center = UNUserNotificationCenter.current()
        let now = Date()
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm"
        dateFormatter.timeZone = TimeZone(identifier: "Asia/Taipei") ?? .current
        
        for appt in appointments {
            let reqId = "hervive_due_local_\(appt.id)"
            
            // 若預約已完成或已取消，移除已排程提醒
            if appt.status == "complete" || appt.status == "cancelled" {
                center.removePendingNotificationRequests(withIdentifiers: [reqId])
                continue
            }
            
            // 僅對已確認之預約排程提醒
            guard appt.status == "confirmed" || appt.status == "Confirmed" else { continue }
            
            let dateStr = "\(appt.date) \(appt.start_time)"
            guard let targetDate = dateFormatter.date(from: dateStr) else { continue }
            
            // 若時間在未來，預排系統通知
            if targetDate > now {
                let calendar = Calendar.current
                let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: targetDate)
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                
                let content = UNMutableNotificationContent()
                content.title = "赫琟美學 · 預約時間已到請店家點收"
                let client = appt.client_name ?? "客戶"
                content.body = "預約時間已到！顧客：\(client)（\(appt.start_time)），請至 App 進行點收履約與堂數扣減。"
                content.sound = .default
                content.userInfo = [
                    "notification_id": "appt-due-\(appt.id)",
                    "type": "appointment_due",
                    "appointment_id": appt.id
                ]
                
                let request = UNNotificationRequest(identifier: reqId, content: content, trigger: trigger)
                center.add(request) { error in
                    if let error = error {
                        print("⚠️ 本地排程點收提醒失敗 (\(reqId)):", error.localizedDescription)
                    }
                }
            }
        }
    }
    
    /// 更新手機 App 桌面圖示角標
    private func updateApplicationBadge(count: Int) {
        if #available(iOS 16.0, *) {
            UNUserNotificationCenter.current().setBadgeCount(count) { _ in }
        } else {
            UIApplication.shared.applicationIconBadgeNumber = count
        }
    }
    
    // MARK: - UNUserNotificationCenterDelegate
    
    /// 🌟 前景推播呈現：當 App 在使用中 (Foreground)，依然於手機螢幕頂端滑出原生橫幅並發出提示音
    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        if #available(iOS 14.0, *) {
            completionHandler([.banner, .sound, .badge, .list])
        } else {
            completionHandler([.alert, .sound, .badge])
        }
    }
    
    /// 🌟 點擊推播橫幅：當使用者在鎖定畫面、橫幅或通知中心點擊通知時喚醒並導航至對應功能
    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        let notifId = userInfo["notification_id"] as? String
        let notifType = userInfo["type"] as? String ?? ""
        
        Task { @MainActor in
            if let id = notifId {
                await NotificationService.shared.markAsRead(id: id)
            }
            
            // 🌟 點擊通知導航跳轉：預約相關（預約確認、時間更改、點收提醒、預約取消）一律精準導向「預約管理」
            if notifType.contains("financial") {
                NotificationService.shared.navigateTarget = .finance
            } else {
                NotificationService.shared.navigateTarget = .appointments
            }
        }
        completionHandler()
    }
    
    /// 標示單筆為已讀 (POST /api/admin/notifications/mark-read)
    public func markAsRead(id: String) async {
        if let idx = notifications.firstIndex(where: { $0.id == id }) {
            notifications[idx].read = true
            unreadCount = notifications.filter { !$0.read }.count
            updateApplicationBadge(count: unreadCount)
        }
        
        let payload = ["notification_id": id]
        let _: APIStandardResponse<[String: String]>? = try? await APIService.shared.request(
            path: "/api/admin/notifications/mark-read",
            method: "POST",
            body: payload
        )
    }
    
    /// 全部標示為已讀
    public func markAllAsRead() async {
        for idx in notifications.indices {
            notifications[idx].read = true
        }
        unreadCount = 0
        updateApplicationBadge(count: 0)
        
        struct MarkAllBody: Codable {
            let mark_all: Bool
        }
        let _: APIStandardResponse<[String: String]>? = try? await APIService.shared.request(
            path: "/api/admin/notifications/mark-read",
            method: "POST",
            body: MarkAllBody(mark_all: true)
        )
    }
    
    /// 實體刪除單筆通知
    public func deleteNotification(id: String) async {
        notifications.removeAll { $0.id == id }
        unreadCount = notifications.filter { !$0.read }.count
        updateApplicationBadge(count: unreadCount)
        
        let _: APIStandardResponse<[String: String]>? = try? await APIService.shared.request(
            path: "/api/admin/notifications",
            method: "DELETE",
            queryParams: ["notification_id": id]
        )
    }
    
    /// 全部清空通知
    public func clearAllNotifications() async {
        notifications.removeAll()
        unreadCount = 0
        updateApplicationBadge(count: 0)
        
        let _: APIStandardResponse<[String: String]>? = try? await APIService.shared.request(
            path: "/api/admin/notifications",
            method: "DELETE",
            queryParams: ["clear_all": "true"]
        )
    }
}
