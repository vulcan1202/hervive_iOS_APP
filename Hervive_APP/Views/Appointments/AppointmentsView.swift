//
//  AppointmentsView.swift
//  Hervive_APP
//

import SwiftUI

public struct AppointmentsView: View {
    @State private var appointments: [Appointment] = []
    @State private var beauticians: [Beautician] = []
    @State private var isLoading: Bool = false
    @State private var searchText: String = ""
    @State private var selectedStatusFilter: String = "all" // "all", "confirmed", "pending", "cancelled"
    
    // Date filter states
    @State private var selectedDatePreset: String = "all" // "all", "today", "tomorrow", "this_week", "this_month", "custom"
    @State private var customStartDate: Date = Date()
    @State private var customEndDate: Date = Date()
    
    @State private var toast: ToastMessage? = nil
    
    // Modal state
    @State private var showAddManualAppointmentSheet: Bool = false
    @State private var selectedAppointmentForDetail: Appointment? = nil
    @State private var selectedAppointmentForQuestionnaire: Appointment? = nil
    @State private var selectedAppointmentForEditTime: Appointment? = nil
    @State private var selectedAppointmentForComplete: Appointment? = nil
    @State private var editingNotesAppointment: Appointment? = nil
    @State private var adminNotesText: String = ""
    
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
        case "tomorrow":
            if let tom = calendar.date(byAdding: .day, value: 1, to: now) {
                let s = formatter.string(from: tom)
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
        return appointments.filter { appt in
            // 1. 預約管理不顯示已完成 (已完成保留在「已完成履約」清單中)
            if appt.status == "complete" {
                return false
            }
            
            // 2. Status filter
            if selectedStatusFilter != "all" {
                if appt.status != selectedStatusFilter {
                    return false
                }
            }
            
            // 3. Date range filter
            let (startD, endD) = dateFilterRange
            if let s = startD, !s.isEmpty {
                if appt.date < s { return false }
            }
            if let e = endD, !e.isEmpty {
                if appt.date > e { return false }
            }
            
            // 4. Search text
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
        }.sorted { a1, a2 in
            if a1.date == a2.date {
                return a1.start_time < a2.start_time
            }
            return a1.date < a2.date
        }
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    BrandHeaderView(
                        title: "預約管理清單",
                        subtitle: "門市預約審核、指派美容師、日期範圍篩選與現場扣堂點收"
                    )
                    
                    // Search & Filters Bar
                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            SearchBarView(text: $searchText, placeholder: "搜尋客戶姓名、電話、單號或美容師...")
                            
                            Button {
                                showAddManualAppointmentSheet = true
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "calendar.badge.plus")
                                    Text("代約")
                                }
                                .font(.system(size: 13, weight: .bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color(red: 135/255, green: 109/255, blue: 90/255))
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        
                        // Status Filter Tabs
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                filterTabButton(title: "全部預約", key: "all")
                                filterTabButton(title: "已確認", key: "confirmed")
                                filterTabButton(title: "待審核", key: "pending")
                                filterTabButton(title: "已取消", key: "cancelled")
                            }
                            .padding(.horizontal, 2)
                        }
                        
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
                                datePresetButton(title: "明天", key: "tomorrow")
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
                    
                    // Appointments List
                    if isLoading && appointments.isEmpty {
                        Spacer()
                        ProgressView("載入預約資料中...")
                            .tint(Theme.emerald)
                        Spacer()
                    } else if filteredAppointments.isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "calendar.badge.clock")
                                .font(.system(size: 48))
                                .foregroundStyle(Theme.emeraldLight.opacity(0.5))
                            Text("查無任何符合條件的預約紀錄")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 14) {
                                ForEach(filteredAppointments) { appt in
                                    appointmentCard(appt)
                                }
                            }
                            .padding(16)
                        }
                        .refreshable {
                            await refreshData()
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .toast(message: $toast)
            .task {
                await refreshData()
            }
            // Sheets
            .sheet(isPresented: $showAddManualAppointmentSheet) {
                AddManualAppointmentSheet(beauticians: beauticians) {
                    Task { await refreshData() }
                }
            }
            .sheet(item: $selectedAppointmentForDetail) { appt in
                AppointmentDetailSheet(appointment: appt)
            }
            .sheet(item: $selectedAppointmentForQuestionnaire) { appt in
                QuestionnaireSheet(userId: appt.user_id, clientName: appt.displayClientName)
            }
            .sheet(item: $selectedAppointmentForEditTime) { appt in
                EditTimeSheet(appointment: appt) {
                    Task { await refreshData() }
                }
            }
            .sheet(item: $selectedAppointmentForComplete) { appt in
                CompleteAppointmentSheet(appointment: appt, beauticians: beauticians) {
                    Task { await refreshData() }
                }
            }
            .sheet(item: $editingNotesAppointment) { appt in
                adminNotesSheet(appt)
            }
        }
    }
    
    // MARK: - Appointment Card View
    
    private func appointmentCard(_ appt: Appointment) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header Row: Status Badge & Code & Detail Action
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "calendar")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.emerald)
                    Text("\(appt.date) \(appt.start_time)")
                        .font(.system(size: 15, weight: .black, design: .monospaced))
                        .foregroundStyle(Theme.emerald)
                }
                
                Spacer()
                
                StatusBadgeView(
                    text: appt.parsedStatus.title,
                    color: appt.parsedStatus.badgeColor,
                    bgColor: appt.parsedStatus.badgeBgColor,
                    iconName: appt.parsedStatus.iconName
                )
            }
            
            // Client Name & Contact Info
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(appt.displayClientName)
                            .font(.system(size: 17, weight: .black))
                            .foregroundStyle(appt.isGhostClient ? Color.purple : Theme.emerald)
                        
                        if let phone = appt.client_phone, !phone.isEmpty {
                            Text(phone)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    
                    Text("預約單號: \(appt.appointment_code)")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Theme.textMuted)
                }
                
                Spacer()
                
                // Details button
                Button {
                    selectedAppointmentForDetail = appt
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "person.crop.circle.fill")
                        Text("詳細")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.surface)
                    .foregroundStyle(Theme.textPrimary)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Theme.border, lineWidth: 1))
                }
            }
            
            // 🌟 左邊：第 X 次履約（簡潔無多餘文字） | 右邊：美容師指派管理
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 11))
                    Text("第 \(appt.visitCount) 次履約")
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.orange.opacity(0.12))
                .foregroundStyle(Color.orange)
                .clipShape(Capsule())
                
                Spacer()
                
                Menu {
                    Button("未指派美容師") {
                        updateBeautician(apptId: appt.id, beauticianId: nil)
                    }
                    ForEach(beauticians) { b in
                        Button(b.name) {
                            updateBeautician(apptId: appt.id, beauticianId: b.id)
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "scissors")
                            .font(.system(size: 11))
                        Text(appt.displayBeauticianName)
                            .font(.system(size: 12, weight: .bold))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.emerald.opacity(0.1))
                    .foregroundStyle(Theme.emerald)
                    .clipShape(Capsule())
                }
            }
            
            // Notes preview
            if let userNotes = appt.user_notes, !userNotes.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text("顧客備註:")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.pending)
                    Text(userNotes)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(8)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            
            if let notes = appt.notes, !notes.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text("內部備註:")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.emeraldLight)
                    Text(notes)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(8)
                .background(Theme.emerald.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            
            Divider()
            
            // Action Buttons
            HStack(spacing: 8) {
                // Questionnaire button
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
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.border, lineWidth: 1))
                }
                
                // Edit Time
                if appt.status != "cancelled" && appt.status != "complete" {
                    Button {
                        selectedAppointmentForEditTime = appt
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.arrow.2.circlepath")
                            Text("改期")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Theme.surface)
                        .foregroundStyle(Theme.textSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.border, lineWidth: 1))
                    }
                }
                
                // Notes Edit
                Button {
                    adminNotesText = appt.notes ?? ""
                    editingNotesAppointment = appt
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 13))
                        .padding(8)
                        .background(Theme.surface)
                        .foregroundStyle(Theme.textSecondary)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                }
                
                Spacer()
                
                // Primary Action Button (Approve / Complete / Cancel)
                if appt.status == "pending" {
                    Button {
                        updateStatus(apptId: appt.id, status: "confirmed")
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark")
                            Text("核准")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Theme.emerald)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
                
                if appt.status == "confirmed" {
                    Button {
                        selectedAppointmentForComplete = appt
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("點收完成")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Theme.success)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
                
                if appt.status != "cancelled" && appt.status != "complete" {
                    Button {
                        updateStatus(apptId: appt.id, status: "cancelled")
                    } label: {
                        Text("取消")
                            .font(.system(size: 12, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Theme.dangerBg)
                            .foregroundStyle(Theme.danger)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }
        }
        .padding(16)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
    }
    
    private func filterTabButton(title: String, key: String) -> some View {
        let isSelected = selectedStatusFilter == key
        return Button {
            selectedStatusFilter = key
        } label: {
            Text(title)
                .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Theme.emerald : Color.white)
                .foregroundStyle(isSelected ? .white : Theme.textSecondary)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(isSelected ? Theme.emerald : Theme.border, lineWidth: 1)
                )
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
    
    // MARK: - Admin Notes Sheet
    
    private func adminNotesSheet(_ appt: Appointment) -> some View {
        NavigationStack {
            Form {
                Section("管理員內部備註") {
                    TextEditor(text: $adminNotesText)
                        .frame(minHeight: 120)
                }
            }
            .navigationTitle("編輯備註 - \(appt.displayClientName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { editingNotesAppointment = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        saveAdminNotes(apptId: appt.id, notes: adminNotesText)
                        editingNotesAppointment = nil
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
    
    // MARK: - API Calls
    
    private func refreshData() async {
        isLoading = true
        async let apptTask: APIStandardResponse<[Appointment]> = APIService.shared.request(path: "/api/appointments")
        async let beauTask: APIStandardResponse<[Beautician]> = APIService.shared.request(path: "/api/beauticians")
        
        do {
            let (apptRes, beauRes) = try await (apptTask, beauTask)
            await MainActor.run {
                self.appointments = apptRes.data ?? []
                self.beauticians = beauRes.data ?? []
                self.isLoading = false
                NotificationService.shared.scheduleAppointmentDueReminders(appointments: self.appointments)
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
    
    private func updateBeautician(apptId: Int, beauticianId: Int?) {
        Task {
            do {
                struct AssignBody: Codable {
                    let id: Int
                    let beautician_id: Int?
                }
                let body = AssignBody(id: apptId, beautician_id: beauticianId)
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/appointments",
                    method: "PATCH",
                    body: body
                )
                await refreshData()
                await MainActor.run {
                    toast = ToastMessage(message: "已指派美容師")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: "指派失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
    
    private func updateStatus(apptId: Int, status: String) {
        Task {
            do {
                struct StatusBody: Codable {
                    let id: Int
                    let status: String
                }
                let body = StatusBody(id: apptId, status: status)
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/appointments",
                    method: "PATCH",
                    body: body
                )
                await refreshData()
                await MainActor.run {
                    toast = ToastMessage(message: "預約狀態已更新")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: "操作失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
    
    private func saveAdminNotes(apptId: Int, notes: String) {
        Task {
            do {
                struct NotesBody: Codable {
                    let id: Int
                    let notes: String
                }
                let body = NotesBody(id: apptId, notes: notes)
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/appointments",
                    method: "PATCH",
                    body: body
                )
                await refreshData()
                await MainActor.run {
                    toast = ToastMessage(message: "內部備註已成功儲存")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: "備註儲存失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
}
