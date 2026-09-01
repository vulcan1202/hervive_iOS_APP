//
//  AppConfig.swift
//  Hervive_APP
//

import Foundation

public enum AppConfig {
    /// 後端 API 端點 (Cloudflare Workers)
    public static let currentBaseURL = "https://reserve-backend.gta510564.workers.dev"
    
    /// 本地儲存鍵名
    public enum StorageKeys {
        public static let adminToken = "admin_token"
        public static let savedAdminUsername = "saved_admin_username"
    }
    
    /// App 版本
    public static let appVersion = "2.4 (Native iOS)"
}
