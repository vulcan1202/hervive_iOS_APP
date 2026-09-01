//
//  Hervive_APPApp.swift
//  Hervive_APP
//

import SwiftUI

@main
struct Hervive_APPApp: App {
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
        
        // 註冊 iOS 原生通知代理人與權限
        NotificationService.shared.setupNotifications()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authService)
                .environmentObject(notificationService)
                .onAppear {
                    if authService.isAuthenticated {
                        notificationService.startPolling()
                    }
                }
        }
    }
}
