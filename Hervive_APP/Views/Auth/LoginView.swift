//
//  LoginView.swift
//  Hervive_APP
//

import SwiftUI

public struct LoginView: View {
    @ObservedObject var authService = AuthService.shared
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var isLoading: Bool = false
    @State private var toast: ToastMessage? = nil
    
    public init() {}
    
    public var body: some View {
        ZStack {
            Theme.background
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 28) {
                    Spacer(minLength: 40)
                    
                    // Brand Logo & Title
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Theme.emerald)
                                .frame(width: 80, height: 80)
                                .shadow(color: Theme.emerald.opacity(0.3), radius: 12, x: 0, y: 6)
                            
                            Image(systemName: "sparkles")
                                .font(.system(size: 36))
                                .foregroundStyle(Theme.surface)
                        }
                        
                        Text("赫琟美學 HERVIVE")
                            .font(.system(size: 26, weight: .black, design: .serif))
                            .foregroundStyle(Theme.emerald)
                            .tracking(2)
                        
                        Text("門市營運與預約管理系統")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    
                    // Login Card
                    VStack(spacing: 20) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("管理員登入")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(Theme.emerald)
                            
                            Text("請輸入後台管理帳號與密碼以存取門市資料")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        
                        CustomTextField(
                            label: "帳號 / Username",
                            text: $username,
                            placeholder: "請輸入管理員帳號",
                            iconName: "person.fill"
                        )
                        
                        CustomTextField(
                            label: "密碼 / Password",
                            text: $password,
                            placeholder: "請輸入密碼",
                            isSecure: true,
                            iconName: "lock.fill"
                        )
                        
                        // Submit Button
                        Button {
                            handleLogin()
                        } label: {
                            HStack(spacing: 8) {
                                if isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Image(systemName: "arrow.right.circle.fill")
                                        .font(.system(size: 16))
                                    Text("登入系統")
                                        .font(.system(size: 15, weight: .bold))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Theme.emerald)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: Theme.emerald.opacity(0.3), radius: 8, x: 0, y: 4)
                        }
                        .disabled(isLoading || username.isEmpty || password.isEmpty)
                        .opacity((username.isEmpty || password.isEmpty) ? 0.6 : 1.0)
                    }
                    .padding(24)
                    .doubleBezelCard(outerPadding: 3, cornerRadius: 24)
                    .padding(.horizontal, 20)
                    
                    Spacer(minLength: 30)
                }
            }
        }
        .toast(message: $toast)
        .onAppear {
            if let saved = UserDefaults.standard.string(forKey: AppConfig.StorageKeys.savedAdminUsername) {
                self.username = saved
            }
        }
    }
    
    private func handleLogin() {
        guard !username.isEmpty, !password.isEmpty else { return }
        isLoading = true
        
        Task {
            do {
                _ = try await authService.login(username: username, password: password)
                await MainActor.run {
                    isLoading = false
                    NotificationService.shared.startPolling()
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    toast = ToastMessage(message: error.localizedDescription, isError: true)
                }
            }
        }
    }
}
