//
//  AuthService.swift
//  Hervive_APP
//

import Foundation
import Combine

@MainActor
public final class AuthService: ObservableObject {
    public static let shared = AuthService()
    
    @Published public var currentUser: AdminUser?
    @Published public var isAuthenticated: Bool = false
    @Published public var isCheckingAuth: Bool = false
    @Published public var errorMessage: String?
    
    private init() {
        // 如果有既有 Token，嘗試恢復登入狀態
        if APIService.shared.authToken != nil {
            Task {
                await checkAuth()
            }
        }
    }
    
    /// 檢查 Session 有效性 (GET /api/admin/me)
    @discardableResult
    public func checkAuth() async -> Bool {
        guard APIService.shared.authToken != nil else {
            self.isAuthenticated = false
            self.currentUser = nil
            return false
        }
        
        self.isCheckingAuth = true
        defer { self.isCheckingAuth = false }
        
        do {
            let res: APIStandardResponse<AdminMeResponse.AdminMeData> = try await APIService.shared.request(path: "/api/admin/me")
            if res.success == true, let admin = res.data?.admin {
                self.currentUser = admin
                self.isAuthenticated = true
                return true
            } else {
                self.currentUser = nil
                self.isAuthenticated = false
                APIService.shared.authToken = nil
                return false
            }
        } catch {
            print("Check auth failed:", error.localizedDescription)
            self.currentUser = nil
            self.isAuthenticated = false
            APIService.shared.authToken = nil
            return false
        }
    }
    
    /// 管理員登入 (POST /api/admin/login)
    public func login(username: String, password: String) async throws -> Bool {
        self.errorMessage = nil
        let payload: [String: String] = [
            "username": username.trimmingCharacters(in: .whitespacesAndNewlines),
            "password": password
        ]
        
        do {
            let res: APIStandardResponse<AdminLoginResponse.AdminLoginData> = try await APIService.shared.request(
                path: "/api/admin/login",
                method: "POST",
                body: payload
            )
            
            if res.success == true {
                if let token = res.data?.token {
                    APIService.shared.authToken = token
                }
                if let admin = res.data?.admin {
                    self.currentUser = admin
                } else {
                    self.currentUser = AdminUser(id: 1, username: username, role: "admin")
                }
                self.isAuthenticated = true
                UserDefaults.standard.set(username, forKey: AppConfig.StorageKeys.savedAdminUsername)
                return true
            } else {
                let msg = res.error ?? res.message ?? "帳號或密碼錯誤"
                self.errorMessage = msg
                throw APIError.serverError(msg)
            }
        } catch {
            self.errorMessage = error.localizedDescription
            throw error
        }
    }
    
    /// 管理員登出 (POST /api/admin/logout)
    public func logout() async {
        NotificationService.shared.stopPolling()
        do {
            let _: APIStandardResponse<[String: String]>? = try? await APIService.shared.request(
                path: "/api/admin/logout",
                method: "POST"
            )
        }
        APIService.shared.authToken = nil
        self.currentUser = nil
        self.isAuthenticated = false
    }
}
