//
//  CompletedAppointmentsView.swift
//  Hervive_APP
//

import SwiftUI

public struct CompletedAppointmentsView: View {
    @State private var completedAppointments: [Appointment] = []
    @State private var isLoading: Bool = false
    @State private var searchText: String = ""
    
    // Date filter state
    @State private var selectedDatePreset: String = "all" // "all", "today", "yesterday", "this_week", "this_month", "custom"
    @State private var customStartDate: Date = Date()
    @State private var customEndDate: Date = Date()
    
    @State private var toast: ToastMessage? = nil
    
    @State private var selectedAppointmentForFulfillment: Appointment? = nil
    @State private var selectedAppointmentForQuestionnaire: Appointment? = nil
    @State private var selectedAppointmentForDetail: Appointment? = nil
    @State private var showRevertAlert: Bool = false
    @State private var appointmentToRevert: Appointment? = nil
    
    public init() {}
    
    private var dateFilterRange: (start: String?, end: String?) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let calendar = Calendar.current
        let now = Date()
        
        switch selectedDatePreset {
        case "today":
            let s = formatter.string(from: now)
            return (s, s)
        case "yesterday":
            if let yest = calendar.date(byAdding: .day, value: -1, to: now) {
                let s = formatter.string(from: yest)
                return (s, s)
            }
            return (nil, nil)
        case "this_week":
            guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: now) else { return (nil, nil) }
            let s = formatter.string(from: weekInterval.start)
            let endDay = calendar.date(byAdding: .day, value: 6, to: weekInterval.start) ?? weekInterval.end
            let e = formatter.string(from: endDay)
            return (s, e)
        case "this_month":
            guard let monthInterval = calendar.dateInterval(of: .month, for: now) else { return (nil, nil) }
            let s = formatter.string(from: monthInterval.start)
            let endDay = calendar.date(byAdding: .day, value: -1, to: monthInterval.end) ?? monthInterval.end
            let e = formatter.string(from: endDay)
            return (s, e)
        case "custom":
            let s = formatter.string(from: customStartDate)
            let e = formatter.string(from: customEndDate)
            return (min(s, e), max(s, e))
        default:
            return (nil, nil)
        }
    }
    
    public var filteredAppointments: [Appointment] {
        return completedAppointments.filter { appt in
            // 1. Date Range Filter
            let (startD, endD) = dateFilterRange
            if let s = startD, !s.isEmpty {
                if appt.date < s { return false }
            }
            if let e = endD, !e.isEmpty {
                if appt.date > e { return false }
            }
            
            // 2. Keyword Search
            if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                let q = searchText.lowercased().trimmingCharacters(in: .whitespaces)
                let name = (appt.client_name ?? "").lowercased()
                let phone = (appt.client_phone ?? "").lowercased()
                let code = appt.appointment_code.lowercased()
                let bName = (appt.beautician_name ?? "").lowercased()
                if !name.contains(q) && !phone.contains(q) && !code.contains(q) && !bName.contains(q) {
                    return false
                }
            }
            return true
        }.sorted { $0.date > $1.date }
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    BrandHeaderView(
                        title: "已完成預約管理",
                        subtitle: "檢視歷史服務履約明細、調閱顧客問卷、日期篩選與核銷反向還原"
                    )
                    
                    VStack(spacing: 8) {
                        SearchBarView(text: $searchText, placeholder: "搜尋已完成客戶姓名、電話或預約單號...")
                        
                        // Date Filter Tabs
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                HStack(spacing: 3) {
                                    Image(systemName: "calendar")
                                        .font(.system(size: 10))
                                    Text("日期:")
                                        .font(.system(size: 11, weight: .bold))
                                }
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.trailing, 2)
                                
                                datePresetButton(title: "全部日期", key: "all")
                                datePresetButton(title: "今天", key: "today")
                                datePresetButton(title: "昨天", key: "yesterday")
                                datePresetButton(title: "本週", key: "this_week")
                                datePresetButton(title: "本月", key: "this_month")
                                datePresetButton(title: "自訂區間", key: "custom")
                            }
                            .padding(.horizontal, 2)
                        }
                        
                        // Custom Date Pickers Bar (when custom is selected)
                        if selectedDatePreset == "custom" {
                            HStack(spacing: 8) {
                                DatePicker("", selection: $customStartDate, displayedComponents: .date)
                                    .labelsHidden()
                                    .tint(Theme.emerald)
                                
                                Text("至")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Theme.textSecondary)
                                
                                DatePicker("", selection: $customEndDate, displayedComponents: .date)
                                    .labelsHidden()
                                    .tint(Theme.emerald)
                                
                                Spacer()
                                
                                Button {
                                    selectedDatePreset = "all"
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(Theme.textMuted)
                                        .font(.system(size: 14))
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Theme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    .overlay(Divider(), alignment: .bottom)
                    
                    if isLoading && completedAppointments.isEmpty {
                        Spacer()
                        ProgressView("載入已完成預約紀錄...")
                            .tint(Theme.emerald)
                        Spacer()
                    } else if filteredAppointments.isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "checkmark.seal")
                                .font(.system(size: 48))
                                .foregroundStyle(Theme.emeraldLight.opacity(0.5))
                            Text("查無符合篩選條件的預約履約紀錄")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 14) {
                                ForEach(filteredAppointments) { appt in
                                    completedCard(appt)
                                }
                            }
                            .padding(16)
                        }
                        .refreshable {
                            await fetchCompletedAppointments()
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .toast(message: $toast)
            .task {
                await fetchCompletedAppointments()
            }
            .sheet(item: $selectedAppointmentForFulfillment) { appt in
                FulfillmentEditSheet(appointment: appt) {
                    Task { await fetchCompletedAppointments() }
                }
            }
            .sheet(item: $selectedAppointmentForQuestionnaire) { appt in
                QuestionnaireSheet(userId: appt.user_id, clientName: appt.displayClientName)
            }
            .sheet(item: $selectedAppointmentForDetail) { appt in
                AppointmentDetailSheet(appointment: appt)
            }
            .alert("反向還原預約狀態", isPresented: $showRevertAlert, presenting: appointmentToRevert) { appt in
                Button("確定還原為待履約", role: .destructive) {
                    revertStatus(appt)
                }
                Button("取消", role: .cancel) {}
            } message: { appt in
                Text("確定要將預約單號「\(appt.appointment_code)」還原為「已確認」狀態嗎？此操作將自動恢復已扣減的包套堂數與產品庫存。")
            }
        }
    }
    
    private func datePresetButton(title: String, key: String) -> some View {
        let isSelected = selectedDatePreset == key
        return Button {
            selectedDatePreset = key
        } label: {
            Text(title)
                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(isSelected ? Theme.emeraldLight : Theme.surface)
                .foregroundStyle(isSelected ? .white : Theme.textPrimary)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(isSelected ? Theme.emeraldLight : Theme.border, lineWidth: 1)
                )
        }
    }
    
    private func completedCard(_ appt: Appointment) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "calendar.badge.checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.success)
                    Text("\(appt.date) \(appt.start_time)")
                        .font(.system(size: 14, weight: .black, design: .monospaced))
                        .foregroundStyle(Theme.emerald)
                }
                
                Spacer()
                
                StatusBadgeView(
                    text: "已完成",
                    color: Theme.success,
                    bgColor: Theme.successBg,
                    iconName: "checkmark.seal.fill"
                )
            }
            
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(appt.displayClientName)
                            .font(.system(size: 16, weight: .black))
                            .foregroundStyle(appt.isGhostClient ? Color.purple : Theme.emerald)
                        
                        Text("第 \(appt.visitCount) 次履約")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.12))
                            .foregroundStyle(Color.orange)
                            .clipShape(Capsule())
                    }
                    
                    Text("預約單號: \(appt.appointment_code) · 美容師: \(appt.displayBeauticianName)")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
            }
            
            Divider()
            
            // Action Buttons Bar
            HStack(spacing: 8) {
                // 1. 履約明細按鈕
                Button {
                    selectedAppointmentForFulfillment = appt
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.text.magnifyingglass")
                        Text("履約明細")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Theme.emerald.opacity(0.1))
                    .foregroundStyle(Theme.emerald)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                
                // 2. 顧客問卷按鈕
                Button {
                    selectedAppointmentForQuestionnaire = appt
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "list.clipboard.fill")
                        Text("問卷")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Theme.surface)
                    .foregroundStyle(Theme.emerald)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))
                }
                
                // 3. 客戶個資按鈕
                Button {
                    selectedAppointmentForDetail = appt
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "person.fill")
                        Text("客戶")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Theme.surface)
                    .foregroundStyle(Theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))
                }
                
                Spacer()
                
                // 4. 反向還原按鈕
                Button {
                    appointmentToRevert = appt
                    showRevertAlert = true
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "arrow.uturn.backward")
                        Text("還原")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 7)
                    .background(Theme.dangerBg)
                    .foregroundStyle(Theme.danger)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding(16)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
    }
    
    private func fetchCompletedAppointments() async {
        isLoading = true
        do {
            let res: APIStandardResponse<[Appointment]> = try await APIService.shared.request(path: "/api/appointments")
            await MainActor.run {
                self.completedAppointments = (res.data ?? []).filter { $0.status == "complete" }
                self.isLoading = false
            }
        } catch {
            guard !Task.isCancelled && (error as? URLError)?.code != .cancelled && !(error is CancellationError) else {
                await MainActor.run { self.isLoading = false }
                return
            }
            await MainActor.run {
                self.isLoading = false
                self.toast = ToastMessage(message: "載入失敗: \(error.localizedDescription)", isError: true)
            }
        }
    }
    
    private func revertStatus(_ appt: Appointment) {
        Task {
            struct PatchBody: Codable {
                let id: Int
                let status: String
            }
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/appointments",
                    method: "PATCH",
                    body: PatchBody(id: appt.id, status: "confirmed")
                )
                await fetchCompletedAppointments()
                await MainActor.run {
                    toast = ToastMessage(message: "已將預約還原為待履約狀態")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: error.localizedDescription, isError: true)
                }
            }
        }
    }
}
