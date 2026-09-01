//
//  SettingsView.swift
//  Hervive_APP
//

import SwiftUI

public struct SettingsView: View {
    @ObservedObject var authService = AuthService.shared
    @State private var beauticians: [Beautician] = []
    @State private var bookingAdvanceDays: Int = 60
    @State private var bookingAdvanceDaysStr: String = "60"
    @State private var bookingEnabled: Bool = true
    
    @State private var isLoading: Bool = false
    @State private var isSavingSettings: Bool = false
    @State private var toast: ToastMessage? = nil
    
    // Beautician modal state
    @State private var showAddBeauticianSheet: Bool = false
    @State private var editingBeautician: Beautician? = nil
    @State private var beauticianToDelete: Beautician? = nil
    @State private var showDeleteAlert: Bool = false
    @State private var showLogoutAlert: Bool = false
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        BrandHeaderView(
                            title: "系統與美容師管理",
                            subtitle: "門市預約規則設定、駐店美容師名單與伺服器端點"
                        )
                        
                        // 1. Online Booking Rules Card
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                HStack(spacing: 8) {
                                    Image(systemName: "calendar.badge.clock")
                                        .foregroundStyle(Theme.emerald)
                                    Text("線上預約開放與規則設定")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(Theme.emerald)
                                }
                                
                                Spacer()
                                
                                Button {
                                    saveSystemSettings()
                                } label: {
                                    Text(isSavingSettings ? "儲存中..." : "儲存設定")
                                        .font(.system(size: 12, weight: .bold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Theme.emerald)
                                        .foregroundStyle(.white)
                                        .clipShape(Capsule())
                                }
                                .disabled(isSavingSettings)
                            }
                            
                            Divider()
                            
                            Toggle(isOn: $bookingEnabled) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("線上預約服務功能")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text(bookingEnabled ? "前台開放顧客線上排約" : "暫停線上預約服務")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                            .tint(Theme.emerald)
                            
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("開放預約未來天數上限")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("顧客線上最多可預約幾天後")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                
                                Spacer()
                                
                                HStack(spacing: 6) {
                                    // 減號按鈕
                                    Button {
                                        if bookingAdvanceDays > 1 {
                                            bookingAdvanceDays -= 1
                                            bookingAdvanceDaysStr = String(bookingAdvanceDays)
                                        }
                                    } label: {
                                        Image(systemName: "minus")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(bookingAdvanceDays > 1 ? Theme.emerald : Theme.textMuted)
                                            .frame(width: 28, height: 28)
                                            .background(Theme.surface)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                                    }
                                    .disabled(bookingAdvanceDays <= 1)
                                    
                                    // 數字輸入與天數標籤
                                    HStack(spacing: 2) {
                                        TextField("天數", text: $bookingAdvanceDaysStr)
                                            .keyboardType(.numberPad)
                                            .multilineTextAlignment(.center)
                                            .font(.system(size: 14, weight: .black, design: .rounded))
                                            .foregroundStyle(Theme.emerald)
                                            .frame(width: 40, height: 30)
                                            .onChange(of: bookingAdvanceDaysStr) { _, newValue in
                                                let filtered = newValue.filter { $0.isNumber }
                                                if let val = Int(filtered), val > 0 {
                                                    bookingAdvanceDays = val
                                                }
                                            }
                                        
                                        Text("天")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(Theme.textSecondary)
                                            .padding(.trailing, 4)
                                    }
                                    .background(Theme.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
                                    
                                    // 加號按鈕
                                    Button {
                                        if bookingAdvanceDays < 365 {
                                            bookingAdvanceDays += 1
                                            bookingAdvanceDaysStr = String(bookingAdvanceDays)
                                        }
                                    } label: {
                                        Image(systemName: "plus")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(bookingAdvanceDays < 365 ? Theme.emerald : Theme.textMuted)
                                            .frame(width: 28, height: 28)
                                            .background(Theme.surface)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                                    }
                                    .disabled(bookingAdvanceDays >= 365)
                                }
                            }
                        }
                        .padding(16)
                        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                        
                        // 2. Beauticians Team Card
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                HStack(spacing: 8) {
                                    Image(systemName: "person.3.fill")
                                        .foregroundStyle(Theme.emerald)
                                    Text("駐店美容師團隊 (\(beauticians.count))")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(Theme.emerald)
                                }
                                
                                Spacer()
                                
                                Button {
                                    showAddBeauticianSheet = true
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "plus.circle.fill")
                                        Text("新增美容師")
                                    }
                                    .font(.system(size: 12, weight: .bold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Theme.emerald)
                                    .foregroundStyle(.white)
                                    .clipShape(Capsule())
                                }
                            }
                            
                            Divider()
                            
                            if beauticians.isEmpty {
                                Text("尚未建立任何美容師名單")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Theme.textMuted)
                                    .padding(.vertical, 8)
                            } else {
                                ForEach(beauticians) { b in
                                    HStack {
                                        Circle()
                                            .fill(Theme.emerald.opacity(0.1))
                                            .frame(width: 32, height: 32)
                                            .overlay(
                                                Image(systemName: "scissors")
                                                    .font(.system(size: 14))
                                                    .foregroundStyle(Theme.emerald)
                                            )
                                        
                                        Text(b.name)
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(Theme.textPrimary)
                                        
                                        Spacer()
                                        
                                        Button {
                                            editingBeautician = b
                                        } label: {
                                            Image(systemName: "pencil")
                                                .font(.system(size: 13))
                                                .foregroundStyle(Theme.textSecondary)
                                                .padding(6)
                                                .background(Theme.surface)
                                                .clipShape(Circle())
                                        }
                                        
                                        Button {
                                            beauticianToDelete = b
                                            showDeleteAlert = true
                                        } label: {
                                            Image(systemName: "trash")
                                                .font(.system(size: 13))
                                                .foregroundStyle(Theme.danger)
                                                .padding(6)
                                                .background(Theme.dangerBg)
                                                .clipShape(Circle())
                                        }
                                    }
                                    .padding(10)
                                    .background(Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
                                }
                            }
                        }
                        .padding(16)
                        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                        
                        // 3. Apple APNs 遠端推播診斷卡片
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                HStack(spacing: 8) {
                                    Image(systemName: "bell.badge.fill")
                                        .foregroundStyle(Theme.emerald)
                                    Text("Apple APNs 遠端推播診斷")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(Theme.emerald)
                                }
                                Spacer()
                            }
                            
                            Divider()
                            
                            // 權限狀態
                            HStack {
                                Text("iOS 系統通知權限")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer()
                                if NotificationService.shared.isAuthorized {
                                    HStack(spacing: 4) {
                                        Image(systemName: "checkmark.circle.fill")
                                        Text("已開啟")
                                    }
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Theme.emerald)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Theme.emerald.opacity(0.1))
                                    .clipShape(Capsule())
                                } else {
                                    Button {
                                        if let url = URL(string: UIApplication.openSettingsURLString) {
                                            UIApplication.shared.open(url)
                                        }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: "exclamationmark.triangle.fill")
                                            Text("未開啟 (點此前往設定)")
                                        }
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Theme.danger)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Theme.dangerBg)
                                        .clipShape(Capsule())
                                    }
                                }
                            }
                            
                            // Device Token 狀態
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("APNs 設備辨識碼 (Device Token)")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(Theme.textSecondary)
                                    Spacer()
                                    if NotificationService.shared.deviceToken != nil {
                                        Text("已註冊綁定")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(Theme.emerald)
                                    } else {
                                        Text("待實機派發")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(Theme.warning)
                                    }
                                }
                                
                                if let token = NotificationService.shared.deviceToken {
                                    Text(token)
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(Theme.textMuted)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                } else {
                                    Text("提示：請在真實 iPhone 實機上安裝執行，iOS 將自動向 Apple 註冊派發專屬 Token。")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Theme.textMuted)
                                }
                            }
                            .padding(10)
                            .background(Theme.surface.opacity(0.6))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            
                            // 測試按鈕區
                            HStack(spacing: 10) {
                                Button {
                                    NotificationService.shared.sendLocalTestPush()
                                    toast = ToastMessage(message: "已送出本機測試通知！請注意上方橫幅與提示音", isError: false)
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "iphone.radiowaves.left.and.right")
                                        Text("本機即時測試")
                                    }
                                    .font(.system(size: 12, weight: .bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Theme.surface)
                                    .foregroundStyle(Theme.emerald)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Theme.borderEmerald, lineWidth: 1)
                                    )
                                }
                                
                                Button {
                                    Task {
                                        let ok = await NotificationService.shared.requestRemoteAPNsTestPush()
                                        if ok {
                                            toast = ToastMessage(message: "已請求雲端 APNs 伺服器發送遠端推播！", isError: false)
                                        } else {
                                            toast = ToastMessage(message: "APNs 請求失敗，請確認後端金鑰設定", isError: true)
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "paperplane.fill")
                                        Text("雲端 APNs 測試")
                                    }
                                    .font(.system(size: 12, weight: .bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Theme.emerald)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }
                        .padding(16)
                        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                        
                        // 4. Admin Account & Logout Card
                        VStack(alignment: .leading, spacing: 14) {
                            Text("管理者帳號與登出")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.emerald)
                            
                            Divider()
                            
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(Theme.emerald)
                                    .frame(width: 44, height: 44)
                                    .overlay(
                                        Text((authService.currentUser?.username.prefix(1) ?? "A").uppercased())
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundStyle(.white)
                                    )
                                
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(authService.currentUser?.username ?? "系統管理員")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(Theme.textPrimary)
                                    
                                    HStack(spacing: 6) {
                                        Text((authService.currentUser?.role ?? "admin").uppercased())
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .foregroundStyle(Theme.emerald)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Theme.emerald.opacity(0.1))
                                            .clipShape(Capsule())
                                        
                                        Text("系統連線正常")
                                            .font(.system(size: 11))
                                            .foregroundStyle(Theme.textSecondary)
                                    }
                                }
                                
                                Spacer()
                            }
                            .padding(12)
                            .background(Theme.surface.opacity(0.6))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            
                            // Logout Button
                            Button {
                                showLogoutAlert = true
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "rectangle.portrait.and.arrow.right")
                                    Text("登出管理員帳號")
                                        .font(.system(size: 14, weight: .bold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Theme.dangerBg)
                                .foregroundStyle(Theme.danger)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        .padding(16)
                        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
                    }
                    .padding(16)
                }
                .refreshable {
                    await fetchSettingsAndBeauticians()
                }
            }
            .navigationBarHidden(true)
            .toast(message: $toast)
            .task {
                await fetchSettingsAndBeauticians()
            }
            .sheet(isPresented: $showAddBeauticianSheet) {
                BeauticianEditSheet(beautician: nil) {
                    Task { await fetchSettingsAndBeauticians() }
                }
            }
            .sheet(item: $editingBeautician) { b in
                BeauticianEditSheet(beautician: b) {
                    Task { await fetchSettingsAndBeauticians() }
                }
            }
            .alert("刪除美容師", isPresented: $showDeleteAlert, presenting: beauticianToDelete) { b in
                Button("確定刪除", role: .destructive) {
                    deleteBeautician(b)
                }
                Button("取消", role: .cancel) {}
            } message: { b in
                Text("確定要將美容師「\(b.name)」從名單中移除嗎？")
            }
            .alert("登出系統", isPresented: $showLogoutAlert) {
                Button("確定登出", role: .destructive) {
                    Task { await authService.logout() }
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("確定要登出赫琟管理後台嗎？")
            }
        }
    }
    
    private func fetchSettingsAndBeauticians() async {
        isLoading = true
        async let beauTask: APIStandardResponse<[Beautician]> = APIService.shared.request(path: "/api/beauticians")
        async let setTask: APIStandardResponse<SystemSettings> = APIService.shared.request(path: "/api/settings")
        
        do {
            let (bRes, sRes) = try await (beauTask, setTask)
            await MainActor.run {
                self.beauticians = bRes.data ?? []
                if let s = sRes.data {
                    self.bookingAdvanceDays = s.booking_advance_days
                    self.bookingAdvanceDaysStr = String(s.booking_advance_days)
                    self.bookingEnabled = s.booking_enabled
                }
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
    
    private func saveSystemSettings() {
        isSavingSettings = true
        let days = Int(bookingAdvanceDaysStr) ?? bookingAdvanceDays
        let body = SystemSettings(booking_advance_days: days, booking_enabled: bookingEnabled)
        
        Task {
            do {
                let _: APIStandardResponse<EmptyData>? = try await APIService.shared.request(
                    path: "/api/settings",
                    method: "PUT",
                    body: body
                )
                await MainActor.run {
                    isSavingSettings = false
                    toast = ToastMessage(message: "✅ 預約系統設定已成功更新！")
                }
            } catch {
                await MainActor.run {
                    isSavingSettings = false
                    toast = ToastMessage(message: "儲存失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
    
    private func deleteBeautician(_ beautician: Beautician) {
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/beauticians",
                    method: "DELETE",
                    queryParams: ["id": String(beautician.id)]
                )
                await fetchSettingsAndBeauticians()
                await MainActor.run {
                    toast = ToastMessage(message: "已刪除美容師")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: error.localizedDescription, isError: true)
                }
            }
        }
    }
}
