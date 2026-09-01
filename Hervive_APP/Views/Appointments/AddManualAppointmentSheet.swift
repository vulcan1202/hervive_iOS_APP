//
//  AddManualAppointmentSheet.swift
//  Hervive_APP
//
//

import SwiftUI

public enum ManualBookingMode: String, CaseIterable, Identifiable {
    case newGhost = "new_ghost"
    case existingUser = "existing_user"
    
    public var id: String { rawValue }
    
    public var title: String {
        switch self {
        case .newGhost: return "👻 建立幽靈客戶"
        case .existingUser: return "🔍 選擇現有會員"
        }
    }
}

public struct AddManualAppointmentSheet: View {
    public let initialDateString: String?
    public let beauticians: [Beautician]
    public var onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var bookingMode: ManualBookingMode = .newGhost
    
    // 模式一：幽靈客戶資料
    @State private var lastName: String = ""
    @State private var firstName: String = ""
    @State private var phone: String = ""
    
    // 模式二：現有會員選取
    @State private var selectedUserId: Int? = nil
    @State private var users: [User] = []
    @State private var isLoadingUsers: Bool = false
    @State private var showUserPicker: Bool = false
    
    // 預約時段設定
    @State private var appointmentDate: Date = Date()
    @State private var selectedTime: String = "14:00"
    @State private var selectedBeauticianId: Int? = nil
    @State private var notes: String = ""
    
    @State private var isSaving: Bool = false
    @State private var toast: ToastMessage? = nil
    
    private let timeSlots: [String] = [
        "10:00", "10:30", "11:00", "11:30", "12:00", "12:30",
        "13:00", "13:30", "14:00", "14:30", "15:00", "15:30",
        "16:00", "16:30", "17:00", "17:30", "18:00", "18:30",
        "19:00", "19:30", "20:00"
    ]
    
    public init(
        initialDateString: String? = nil,
        beauticians: [Beautician] = [],
        onSaved: @escaping () -> Void
    ) {
        self.initialDateString = initialDateString
        self.beauticians = beauticians
        self.onSaved = onSaved
    }
    
    private var selectedUser: User? {
        users.first(where: { $0.id == selectedUserId })
    }
    
    private var formattedDateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: appointmentDate)
    }
    
    public var body: some View {
        NavigationStack {
            Form {
                // 1. 預約客戶模式選擇
                Section {
                    Picker("代約模式", selection: $bookingMode) {
                        ForEach(ManualBookingMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("客戶來源模式")
                } footer: {
                    if bookingMode == .newGhost {
                        Text("幽靈客戶免設密碼、免綁 LINE。客戶日後透過 LINE 官方帳號註冊且手機號碼相符時，系統將自動比對轉正並繼承所有紀錄。")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                
                // 2. 客戶資料填寫 / 選擇
                if bookingMode == .newGhost {
                    Section("幽靈客戶基本資料") {
                        HStack {
                            Text("姓氏")
                                .font(.system(size: 14, weight: .medium))
                                .frame(width: 70, alignment: .leading)
                            TextField("例如：王", text: $lastName)
                                .textInputAutocapitalization(.never)
                        }
                        
                        HStack {
                            Text("名字 / 稱呼")
                                .font(.system(size: 14, weight: .medium))
                                .frame(width: 70, alignment: .leading)
                            TextField("例如：小美", text: $firstName)
                                .textInputAutocapitalization(.never)
                        }
                        
                        HStack {
                            Text("手機號碼")
                                .font(.system(size: 14, weight: .medium))
                                .frame(width: 70, alignment: .leading)
                            TextField("例如：0912345678", text: $phone)
                                .keyboardType(.phonePad)
                        }
                    }
                } else {
                    Section("選擇現有客戶 / 既有幽靈客戶") {
                        if let u = selectedUser {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(u.isGhost ? Color.purple : Theme.emerald)
                                    .frame(width: 38, height: 38)
                                    .overlay(
                                        Text(String(u.fullName.prefix(1)))
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(.white)
                                    )
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(u.fullName)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(Theme.textPrimary)
                                        
                                        Text(u.isGhost ? "👻 幽靈" : "🌐 正式")
                                            .font(.system(size: 10, weight: .bold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(u.isGhost ? Color.purple.opacity(0.12) : Theme.emerald.opacity(0.12))
                                            .foregroundStyle(u.isGhost ? Color.purple : Theme.emerald)
                                            .clipShape(Capsule())
                                    }
                                    
                                    if let phone = u.phone, !phone.isEmpty {
                                        Text(phone)
                                            .font(.system(size: 12, design: .monospaced))
                                            .foregroundStyle(Theme.textSecondary)
                                    }
                                }
                                
                                Spacer()
                                
                                Button {
                                    showUserPicker = true
                                } label: {
                                    Text("更換")
                                        .font(.system(size: 12, weight: .bold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Theme.surface)
                                        .foregroundStyle(Theme.emerald)
                                        .clipShape(Capsule())
                                        .overlay(Capsule().stroke(Theme.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 2)
                        } else {
                            Button {
                                showUserPicker = true
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "person.crop.circle.badge.plus")
                                        .font(.system(size: 18))
                                        .foregroundStyle(Theme.emerald)
                                    
                                    Text(isLoadingUsers ? "載入客戶清單中..." : "點擊選取客戶")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(Theme.textPrimary)
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(Theme.textMuted)
                                }
                                .padding(.vertical, 4)
                            }
                            .buttonStyle(.plain)
                            .disabled(isLoadingUsers)
                        }
                    }
                }
                
                // 3. 預約時段設定
                Section("預約時段設定") {
                    DatePicker("預約日期", selection: $appointmentDate, displayedComponents: .date)
                        .tint(Theme.emerald)
                    
                    Picker("開始時間", selection: $selectedTime) {
                        ForEach(timeSlots, id: \.self) { slot in
                            Text(slot).tag(slot)
                        }
                    }
                    
                    Picker("指派美容師", selection: $selectedBeauticianId) {
                        Text("未指派").tag(nil as Int?)
                        ForEach(beauticians) { b in
                            Text(b.name).tag(b.id as Int?)
                        }
                    }
                }
                
                // 4. 預約備註
                Section("預約備註 (選填)") {
                    TextField("例如：LINE 私訊想做粉刺淨膚、朋友介紹", text: $notes)
                        .font(.system(size: 14))
                }
                
                // 5. 底部確認按鈕
                Section {
                    Button {
                        submitManualBooking()
                    } label: {
                        HStack(spacing: 6) {
                            if isSaving {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "calendar.badge.plus")
                            }
                            Text(isSaving ? "建立中..." : "⚡ 建立預約並鎖定時段")
                                .font(.system(size: 15, weight: .black))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundStyle(.white)
                    }
                    .listRowBackground(Color(red: 135/255, green: 109/255, blue: 90/255))
                    .disabled(isSaving)
                }
            }
            .navigationTitle("手動代客預約")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "處理中..." : "確認建立") {
                        submitManualBooking()
                    }
                    .disabled(isSaving)
                    .bold()
                }
            }
            .toast(message: $toast)
            .sheet(isPresented: $showUserPicker) {
                UserPickerModal(users: users, selectedUserId: $selectedUserId)
            }
            .task {
                setupInitialDate()
                await fetchUsers()
            }
        }
    }
    
    private func setupInitialDate() {
        guard let dateStr = initialDateString, !dateStr.isEmpty else { return }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        if let d = formatter.date(from: dateStr) {
            appointmentDate = d
        }
    }
    
    private func fetchUsers() async {
        isLoadingUsers = true
        do {
            let res: APIStandardResponse<[User]>? = try await APIService.shared.request(
                path: "/api/users",
                method: "GET"
            )
            await MainActor.run {
                users = res?.data ?? []
                isLoadingUsers = false
            }
        } catch {
            await MainActor.run {
                isLoadingUsers = false
            }
        }
    }
    
    private func submitManualBooking() {
        let trimmedDate = formattedDateString
        guard !trimmedDate.isEmpty else {
            toast = ToastMessage(message: "請選擇預約日期", isError: true)
            return
        }
        
        var ghostPayload: GhostUserPayload? = nil
        var finalUserId: Int? = nil
        
        if bookingMode == .newGhost {
            guard !lastName.trimmingCharacters(in: .whitespaces).isEmpty &&
                  !firstName.trimmingCharacters(in: .whitespaces).isEmpty else {
                toast = ToastMessage(message: "請填寫客戶姓氏與名字", isError: true)
                return
            }
            guard !phone.trimmingCharacters(in: .whitespaces).isEmpty else {
                toast = ToastMessage(message: "請填寫客戶手機號碼", isError: true)
                return
            }
            ghostPayload = GhostUserPayload(
                last_name: lastName.trimmingCharacters(in: .whitespaces),
                first_name: firstName.trimmingCharacters(in: .whitespaces),
                phone: phone.trimmingCharacters(in: .whitespaces),
                notes: notes.trimmingCharacters(in: .whitespaces).isEmpty ? nil : notes.trimmingCharacters(in: .whitespaces)
            )
        } else {
            guard let uid = selectedUserId else {
                toast = ToastMessage(message: "請選擇預約會員", isError: true)
                return
            }
            finalUserId = uid
        }
        
        let requestBody = ManualAppointmentCreateRequest(
            user_id: finalUserId,
            ghost_user: ghostPayload,
            date: trimmedDate,
            start_time: selectedTime,
            beautician_id: selectedBeauticianId,
            status: "confirmed",
            notes: notes.trimmingCharacters(in: .whitespaces).isEmpty ? nil : notes.trimmingCharacters(in: .whitespaces)
        )
        
        isSaving = true
        Task {
            do {
                let _: APIStandardResponse<Appointment>? = try await APIService.shared.request(
                    path: "/api/appointments",
                    method: "POST",
                    body: requestBody
                )
                await MainActor.run {
                    isSaving = false
                    onSaved()
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isSaving = false
                    toast = ToastMessage(message: "建立預約失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
