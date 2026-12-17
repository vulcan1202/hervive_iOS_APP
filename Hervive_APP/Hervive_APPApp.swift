//
//  Hervive_APPApp.swift
//  Hervive_APP
//

import SwiftUI
import UserNotifications

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil
    ) -> Bool {
        NotificationService.shared.setupNotifications()
        application.registerForRemoteNotifications()
        return true
    }
    
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        let tokenString = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        print("📲 [APNs] 成功取得 Apple APNs Device Token: \(tokenString)")
        NotificationService.shared.deviceToken = tokenString
        Task {
            await APIService.shared.uploadDeviceToken(tokenString)
        }
    }
    
    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("⚠️ [APNs] 註冊遠端推播通知失敗:", error.localizedDescription)
    }
}

@main
struct Hervive_APPApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var authService = AuthService.shared
    @StateObject private var notificationService = NotificationService.shared
    
    init() {
        // 設定全域外觀
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(red: 250/255, green: 244/255, blue: 238/255, alpha: 1.0)
        appearance.titleTextAttributes = [
            .foregroundColor: UIColor(red: 21/255, green: 67/255, blue: 55/255, alpha: 1.0)
        ]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authService)
                .environmentObject(notificationService)
                .onAppear {
                    notificationService.setupNotifications()
                    if authService.isAuthenticated {
                        notificationService.startPolling()
                        if let token = notificationService.deviceToken {
                            Task {
                                await APIService.shared.uploadDeviceToken(token)
                            }
                        }
                    }
                }
                .onChange(of: authService.isAuthenticated) { _, isAuthenticated in
                    if isAuthenticated {
                        notificationService.startPolling()
                        if let token = notificationService.deviceToken {
                            Task {
                                await APIService.shared.uploadDeviceToken(token)
                            }
                        }
                    } else {
                        notificationService.stopPolling()
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        notificationService.checkAuthorizationStatus()
                        if authService.isAuthenticated {
                            Task {
                                await notificationService.fetchNotifications()
                            }
                        }
                    }
                }
        }
    }
}
