//
//  CalendarView.swift
//  Hervive_APP
//

import SwiftUI

public struct CalendarGridDay: Identifiable {
    public let id = UUID()
    public let date: Date?
    public let dateString: String
    public let dayNumber: Int
    public let isToday: Bool
    public let dayOfWeek: Int // 0=Sunday, 1=Monday, ...
    public let appointments: [Appointment]
    public let holidays: [Holiday]
    public let isFullDayOff: Bool
    public let isWeeklyOff: Bool
    public let timeOffs: [Holiday]
    
    /// 優先顯示自訂備註事由之休假文字
    public var displayHolidayText: String? {
        // 1. 優先找尋有備註事由的休假紀錄 (例如: 春節、年假、消毒日、出國、事由)
        if let withReason = holidays.first(where: {
            guard let r = $0.reason?.trimmingCharacters(in: .whitespacesAndNewlines) else { return false }
            return !r.isEmpty
        }) {
            return withReason.reason
        }
        
        // 2. 若為全天公休或固定公休但無額外備註
        if isFullDayOff {
            return isWeeklyOff ? "固定公休" : "全天公休"
        }
        
        // 3. 若為特定時段請假
        if let firstTime = timeOffs.first {
            if let s = firstTime.start_time, !s.isEmpty {
                return "\(s)休"
            }
            return "時段休息"
        }
        
        return nil
    }
}

public struct CalendarView: View {
    @State private var appointments: [Appointment] = []
    @State private var holidays: [Holiday] = []
    @State private var beauticians: [Beautician] = []
    
    // 目前月曆顯示的月份錨點與選取的日期
    @State private var currentMonth: Date = Date()
    @State private var selectedDateString: String = ""
    
    @State private var isLoading: Bool = false
    @State private var toast: ToastMessage? = nil
    
    // Modal states
    @State private var showAddManualAppointmentSheet: Bool = false
    @State private var manualBookingInitialDate: String? = nil
    @State private var showAddHolidaySheet: Bool = false
    @State private var selectedApptForDetail: Appointment? = nil
    @State private var selectedApptForQuestionnaire: Appointment? = nil
    @State private var selectedApptForEditTime: Appointment? = nil
    @State private var selectedApptForComplete: Appointment? = nil
    @State private var editingNotesAppointment: Appointment? = nil
    @State private var adminNotesText: String = ""
    
    // Delete appointment confirmation
    @State private var appointmentToDelete: Appointment? = nil
    @State private var showDeleteApptAlert: Bool = false
    
    private let weekDays: [String] = ["日", "一", "二", "三", "四", "五", "六"]
    private let gridColumns: [GridItem] = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    
    public init() {}
    
    // MARK: - Computed Properties
    
    private var currentYearMonthTitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy 年 M 月"
        return formatter.string(from: currentMonth)
    }
    
    private var todayDateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
    
    private var calendarGridDays: [CalendarGridDay?] {
        let calendar = Calendar.current
        guard let monthInterval = calendar.dateInterval(of: .month, for: currentMonth),
              let firstDayOfWeek = calendar.dateComponents([.weekday], from: monthInterval.start).weekday,
              let numberOfDaysInMonth = calendar.range(of: .day, in: .month, for: currentMonth)?.count else {
            return []
        }
        
        var result: [CalendarGridDay?] = []
        
        // 1. 月初前的空白格子 (星期日為 1 -> offset 0)
        let emptyPrefixCount = firstDayOfWeek - 1
        for _ in 0..<emptyPrefixCount {
            result.append(nil)
        }
        
        // 2. 當月的每一天
        let year = calendar.component(.year, from: currentMonth)
        let month = calendar.component(.month, from: currentMonth)
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        
        for day in 1...numberOfDaysInMonth {
            var comp = DateComponents()
            comp.year = year
            comp.month = month
            comp.day = day
            
            let date = calendar.date(from: comp) ?? Date()
            let dateStr = String(format: "%04d-%02d-%02d", year, month, day)
            let dow = (calendar.component(.weekday, from: date) - 1) // 0=Sun
            
            let dayAppts = appointments.filter { $0.date == dateStr && $0.status != "cancelled" }
                .sorted { $0.start_time < $1.start_time }
            
            let isWeekly = holidays.contains { $0.parsedType == .weekly && $0.day_of_week == dow }
            let fullOff = holidays.filter { $0.parsedType == .fullDay && $0.date == dateStr }
            let timeOffs = holidays.filter { $0.parsedType == .timeRange && $0.date == dateStr }
            
            let isFull = isWeekly || !fullOff.isEmpty
            let isToday = (dateStr == todayDateString)
            
            let dayHolidays = holidays.filter { h in
                if h.parsedType == .weekly {
                    return h.day_of_week == dow
                }
                return h.date == dateStr
            }
            
            let gridDay = CalendarGridDay(
                date: date,
                dateString: dateStr,
                dayNumber: day,
                isToday: isToday,
                dayOfWeek: dow,
                appointments: dayAppts,
                holidays: dayHolidays,
                isFullDayOff: isFull,
                isWeeklyOff: isWeekly,
                timeOffs: timeOffs
            )
            
            result.append(gridDay)
        }
        
        return result
    }
    
    private var appointmentsOnSelectedDate: [Appointment] {
        guard !selectedDateString.isEmpty else { return [] }
        return appointments.filter { $0.date == selectedDateString && $0.status != "cancelled" }
            .sorted { $0.start_time < $1.start_time }
    }
    
    private var cancelledAppointmentsOnSelectedDate: [Appointment] {
        guard !selectedDateString.isEmpty else { return [] }
        return appointments.filter { $0.date == selectedDateString && $0.status == "cancelled" }
            .sorted { $0.start_time < $1.start_time }
    }
    
    private var holidaysOnSelectedDate: [Holiday] {
        guard !selectedDateString.isEmpty else { return [] }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let d = formatter.date(from: selectedDateString) else { return [] }
        let calendar = Calendar.current
        let dow = calendar.component(.weekday, from: d) - 1
        
        return holidays.filter { h in
            if h.parsedType == .weekly {
                return h.day_of_week == dow
            } else {
                return h.date == selectedDateString
            }
        }
    }
    
    // MARK: - Main Body
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    BrandHeaderView(
                        title: "排程與行事曆管理",
                        subtitle: "月曆格子一覽預約顧客與休假、快速指派美容師、改期與現場點收"
                    )
                    
                    ScrollView {
                        VStack(spacing: 16) {
                            // 1. Grid Calendar Card
                            monthCalendarCard
                            
                            // 2. Selected Day Detail Section
                            if !selectedDateString.isEmpty {
                                selectedDateHeader
                                holidaysList
                                appointmentsList
                                cancelledAppointmentsList
                            }
                        }
                        .padding(14)
                    }
                    .refreshable {
                        await fetchCalendarData()
                    }
                }
            }
            .navigationBarHidden(true)
            .toast(message: $toast)
            .task {
                if selectedDateString.isEmpty {
                    selectedDateString = todayDateString
                }
                await fetchCalendarData()
            }
            .sheet(isPresented: $showAddManualAppointmentSheet) {
                AddManualAppointmentSheet(initialDateString: manualBookingInitialDate, beauticians: beauticians) {
                    Task { await fetchCalendarData() }
                }
            }
            .sheet(item: $selectedApptForDetail) { appt in
                AppointmentDetailSheet(appointment: appt)
            }
            .sheet(item: $selectedApptForQuestionnaire) { appt in
                QuestionnaireSheet(userId: appt.user_id, clientName: appt.displayClientName)
            }
            .sheet(item: $selectedApptForEditTime) { appt in
                EditTimeSheet(appointment: appt) {
                    Task { await fetchCalendarData() }
                }
            }
            .sheet(item: $selectedApptForComplete) { appt in
                CompleteAppointmentSheet(appointment: appt, beauticians: beauticians) {
                    Task { await fetchCalendarData() }
                }
            }
            .sheet(item: $editingNotesAppointment) { appt in
                adminNotesSheet(appt)
            }
            .sheet(isPresented: $showAddHolidaySheet) {
                AddHolidaySheet {
                    Task { await fetchCalendarData() }
                }
            }
            .alert("刪除預約單", isPresented: $showDeleteApptAlert, presenting: appointmentToDelete) { appt in
                Button("確定刪除", role: .destructive) {
                    deleteAppointment(appt)
                }
                Button("取消", role: .cancel) {}
            } message: { appt in
                Text("確定要將預約單「\(appt.appointment_code) - \(appt.displayClientName)」刪除嗎？此操作無法復原。")
            }
        }
    }
    
    // MARK: - 1. Monthly Grid Calendar Card
    
    private var monthCalendarCard: some View {
        VStack(spacing: 12) {
            // Month Header & Switcher
            HStack {
                Button {
                    changeMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.emerald)
                        .padding(8)
                        .background(Theme.surface)
                        .clipShape(Circle())
                }
                
                Spacer()
                
                HStack(spacing: 6) {
                    Image(systemName: "calendar")
                        .foregroundStyle(Theme.emerald)
                    Text(currentYearMonthTitle)
                        .font(.system(size: 17, weight: .black, design: .serif))
                        .foregroundStyle(Theme.emerald)
                }
                
                Spacer()
                
                Button {
                    changeMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.emerald)
                        .padding(8)
                        .background(Theme.surface)
                        .clipShape(Circle())
                }
                
                Button {
                    currentMonth = Date()
                    selectedDateString = todayDateString
                } label: {
                    Text("今天")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Theme.emerald)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 4)
            
            // Weekday Header
            HStack(spacing: 0) {
                ForEach(weekDays, id: \.self) { w in
                    Text(w)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(w == "日" || w == "六" ? Theme.danger : Theme.emerald)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.vertical, 6)
            .background(Theme.surface.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            
            // 7 Columns Grid
            LazyVGrid(columns: gridColumns, spacing: 4) {
                ForEach(Array(calendarGridDays.enumerated()), id: \.offset) { _, day in
                    if let day = day {
                        dayCellView(day)
                    } else {
                        // Empty spacer cell
                        Rectangle()
                            .fill(Color.clear)
                            .frame(height: 76)
                    }
                }
            }
        }
        .padding(12)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 20)
    }
    
    // MARK: - Day Cell View (格子狀顯示顧客預約與休假內容)
    
    private func dayCellView(_ day: CalendarGridDay) -> some View {
        let isSelected = (day.dateString == selectedDateString)
        
        return Button {
            selectedDateString = day.dateString
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                // Top Row: Day Number + Status Dots
                HStack(spacing: 2) {
                    Text("\(day.dayNumber)")
                        .font(.system(size: 11, weight: day.isToday ? .black : (isSelected ? .bold : .medium)))
                        .foregroundStyle(day.isToday ? .white : (day.dayOfWeek == 0 || day.dayOfWeek == 6 ? Theme.danger : Theme.textPrimary))
                        .frame(width: 20, height: 20)
                        .background(day.isToday ? Theme.emerald : (isSelected ? Theme.emerald.opacity(0.15) : Color.clear))
                        .clipShape(Circle())
                    
                    Spacer(minLength: 0)
                    
                    if day.isFullDayOff {
                        Circle()
                            .fill(Theme.danger)
                            .frame(width: 5, height: 5)
                    } else if !day.timeOffs.isEmpty {
                        Circle()
                            .fill(Theme.warning)
                            .frame(width: 5, height: 5)
                    }
                }
                
                // Content 1: Holiday / Off Banner (優先顯示自訂備註與事由)
                if let holidayText = day.displayHolidayText {
                    Text(holidayText)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(day.isFullDayOff ? Theme.danger : Theme.warning)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 2)
                        .padding(.vertical, 1)
                        .background(day.isFullDayOff ? Theme.dangerBg : Theme.warningBg)
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                }
                
                // Content 2: Booked Customers Badges
                if !day.appointments.isEmpty {
                    VStack(spacing: 1.5) {
                        ForEach(day.appointments.prefix(2)) { appt in
                            Text("\(appt.start_time) \(appt.displayClientName)")
                                .lineLimit(1)
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(appt.isGhostClient ? Color.purple : (appt.status == "confirmed" ? Theme.emerald : (appt.status == "pending" ? Theme.pending : Theme.textPrimary)))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 2)
                                .padding(.vertical, 1)
                                .background(appt.isGhostClient ? Color.purple.opacity(0.12) : (appt.status == "confirmed" ? Theme.emerald.opacity(0.1) : (appt.status == "pending" ? Theme.pendingBg : Theme.surface)))
                                .clipShape(RoundedRectangle(cornerRadius: 3))
                        }
                        
                        if day.appointments.count > 2 {
                            Text("+\(day.appointments.count - 2)筆")
                                .font(.system(size: 7, weight: .bold))
                                .foregroundStyle(Theme.textMuted)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                    }
                }
                
                Spacer(minLength: 0)
            }
            .padding(3)
            .frame(height: 76)
            .background(day.isFullDayOff ? Theme.dangerBg.opacity(0.35) : (isSelected ? Theme.emerald.opacity(0.06) : Color.white))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Theme.emerald : (day.isToday ? Theme.emerald.opacity(0.4) : Theme.border.opacity(0.7)), lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - 2. Selected Day Detail Section
    
    private var selectedDateHeader: some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "clock.badge.checkmark.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.emerald)
                Text("\(selectedDateString) 行程明細")
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(Theme.emerald)
                
                Text("(\(appointmentsOnSelectedDate.count) 組預約)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
            }
            
            Spacer()
            
            HStack(spacing: 6) {
                Button {
                    manualBookingInitialDate = selectedDateString
                    showAddManualAppointmentSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar.badge.plus")
                        Text("手動代約")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(red: 135/255, green: 109/255, blue: 90/255))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                }
                
                Button {
                    showAddHolidaySheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                        Text("設定公休")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.emerald)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                }
            }
        }
        .padding(.horizontal, 4)
    }
    
    @ViewBuilder
    private var holidaysList: some View {
        if !holidaysOnSelectedDate.isEmpty {
            VStack(spacing: 8) {
                ForEach(holidaysOnSelectedDate) { h in
                    holidayRow(h)
                }
            }
        }
    }
    
    private func holidayRow(_ h: Holiday) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "bed.double.fill")
                .font(.system(size: 16))
                .foregroundStyle(Theme.danger)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(h.displayReason)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.danger)
                Text(h.displayDateOrTime)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textSecondary)
            }
            
            Spacer()
            
            Button {
                deleteHoliday(h)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.danger)
                    .padding(6)
                    .background(Theme.dangerBg)
                    .clipShape(Circle())
            }
        }
        .padding(12)
        .background(Theme.dangerBg.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14).stroke(Theme.danger.opacity(0.2), lineWidth: 1)
        )
    }
    
    @ViewBuilder
    private var appointmentsList: some View {
        if appointmentsOnSelectedDate.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(Theme.warning.opacity(0.8))
                Text("本日目前尚無有效預約排程")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(28)
            .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
        } else {
            LazyVStack(spacing: 12) {
                ForEach(appointmentsOnSelectedDate) { appt in
                    calendarAppointmentCard(appt)
                }
            }
        }
    }
    
    @ViewBuilder
    private var cancelledAppointmentsList: some View {
        if !cancelledAppointmentsOnSelectedDate.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("已取消預約 (\(cancelledAppointmentsOnSelectedDate.count))")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.textMuted)
                    .padding(.horizontal, 4)
                
                LazyVStack(spacing: 8) {
                    ForEach(cancelledAppointmentsOnSelectedDate) { appt in
                        calendarAppointmentCard(appt)
                            .opacity(0.7)
                    }
                }
            }
            .padding(.top, 8)
        }
    }
    
    // MARK: - Appointment Item Card
    
    private func calendarAppointmentCard(_ appt: Appointment) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header: Time, Customer & Status
            HStack(alignment: .top) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(appt.start_time)
                            .font(.system(size: 18, weight: .black, design: .monospaced))
                            .foregroundStyle(Theme.emerald)
                        if let end = appt.end_time, !end.isEmpty {
                            Text("至 \(end)")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(Theme.textMuted)
                        }
                    }
                    
                    Divider()
                        .frame(height: 36)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(appt.displayClientName)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(appt.isGhostClient ? Color.purple : Theme.emerald)
                            
                            Text("第 \(appt.visitCount) 次履約")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.12))
                                .foregroundStyle(Color.orange)
                                .clipShape(Capsule())
                            
                            if let phone = appt.client_phone, !phone.isEmpty {
                                Text(phone)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        
                        Text("單號: \(appt.appointment_code)")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(Theme.textMuted)
                    }
                }
                
                Spacer()
                
                StatusBadgeView(
                    text: appt.parsedStatus.title,
                    color: appt.parsedStatus.badgeColor,
                    bgColor: appt.parsedStatus.badgeBgColor
                )
            }
            
            // Course item & Beautician Assignment Row
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.emerald)
                    Text(appt.displayItemsSummary)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                // Beautician Picker Menu
                Menu {
                    Button("未指定美容師") {
                        assignBeautician(apptId: appt.id, beauticianId: nil)
                    }
                    ForEach(beauticians) { b in
                        Button(b.name) {
                            assignBeautician(apptId: appt.id, beauticianId: b.id)
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "scissors")
                            .font(.system(size: 10))
                        Text(appt.displayBeauticianName)
                            .font(.system(size: 11, weight: .bold))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.emerald.opacity(0.1))
                    .foregroundStyle(Theme.emerald)
                    .clipShape(Capsule())
                }
            }
            
            // Notes preview if exists
            if let userNotes = appt.user_notes, !userNotes.isEmpty {
                HStack(alignment: .top, spacing: 4) {
                    Image(systemName: "person.bubble.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.pending)
                    Text("顧客備註: \(userNotes)")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                }
                .padding(8)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            if let notes = appt.notes, !notes.isEmpty {
                HStack(alignment: .top, spacing: 4) {
                    Image(systemName: "note.text")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.emerald)
                    Text("內部備註: \(notes)")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                }
                .padding(8)
                .background(Theme.emerald.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            Divider()
            
            // Action Buttons Bar
            HStack(spacing: 8) {
                // 1. Detail Sheet Button
                Button {
                    selectedApptForDetail = appt
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "doc.text.magnifyingglass")
                        Text("詳細")
                    }
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(Theme.surface)
                    .foregroundStyle(Theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                
                // 2. Questionnaire Button
                Button {
                    selectedApptForQuestionnaire = appt
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "list.clipboard.fill")
                        Text("問卷")
                    }
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(Theme.surface)
                    .foregroundStyle(Theme.emerald)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                
                // 3. Edit Time Button
                if appt.status != "cancelled" && appt.status != "complete" {
                    Button {
                        selectedApptForEditTime = appt
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "clock.arrow.2.circlepath")
                            Text("改期")
                        }
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(Theme.surface)
                        .foregroundStyle(Theme.textSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                
                // 4. Notes Button
                Button {
                    adminNotesText = appt.notes ?? ""
                    editingNotesAppointment = appt
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 11))
                        .padding(6)
                        .background(Theme.surface)
                        .foregroundStyle(Theme.textSecondary)
                        .clipShape(Circle())
                }
                
                Spacer()
                
                // 5. Complete / Confirm / Cancel Status Actions
                if appt.status == "pending" {
                    Button {
                        updateStatus(apptId: appt.id, status: "confirmed")
                    } label: {
                        Text("核准")
                            .font(.system(size: 11, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Theme.emerald)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                }
                
                if appt.status == "confirmed" {
                    Button {
                        selectedApptForComplete = appt
                    } label: {
                        HStack(spacing: 2) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("履約點收")
                        }
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Theme.emerald)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                }
                
                if appt.status != "cancelled" && appt.status != "complete" {
                    Button {
                        updateStatus(apptId: appt.id, status: "cancelled")
                    } label: {
                        Text("取消")
                            .font(.system(size: 11, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Theme.dangerBg)
                            .foregroundStyle(Theme.danger)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                
                // Delete button
                Button {
                    appointmentToDelete = appt
                    showDeleteApptAlert = true
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                        .padding(6)
                        .background(Theme.dangerBg)
                        .foregroundStyle(Theme.danger)
                        .clipShape(Circle())
                }
            }
        }
        .padding(14)
        .doubleBezelCard(outerPadding: 2, cornerRadius: 18)
    }
    
    // MARK: - Admin Notes Sheet
    
    private func adminNotesSheet(_ appt: Appointment) -> some View {
        NavigationStack {
            Form {
                Section("管理員內部備註 (僅後台可見)") {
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
                    .bold()
                }
            }
        }
        .presentationDetents([.medium])
    }
    
    // MARK: - Helper Actions
    
    private func changeMonth(by value: Int) {
        let calendar = Calendar.current
        if let newMonth = calendar.date(byAdding: .month, value: value, to: currentMonth) {
            currentMonth = newMonth
        }
    }
    
    // MARK: - API Calls
    
    private func fetchCalendarData() async {
        isLoading = true
        async let apptTask: APIStandardResponse<[Appointment]> = APIService.shared.request(path: "/api/appointments")
        async let holiTask: APIStandardResponse<[Holiday]> = APIService.shared.request(path: "/api/holidays")
        async let beauTask: APIStandardResponse<[Beautician]> = APIService.shared.request(path: "/api/beauticians")
        
        do {
            let (apptRes, holiRes, beauRes) = try await (apptTask, holiTask, beauTask)
            await MainActor.run {
                self.appointments = apptRes.data ?? []
                self.holidays = holiRes.data ?? []
                self.beauticians = beauRes.data ?? []
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
                self.toast = ToastMessage(message: "載入資料失敗: \(error.localizedDescription)", isError: true)
            }
        }
    }
    
    private func assignBeautician(apptId: Int, beauticianId: Int?) {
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
                await fetchCalendarData()
                await MainActor.run {
                    toast = ToastMessage(message: "已更新指派美容師")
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
                await fetchCalendarData()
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
                await fetchCalendarData()
                await MainActor.run {
                    toast = ToastMessage(message: "備註已成功儲存")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: "備註儲存失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
    
    private func deleteAppointment(_ appt: Appointment) {
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/appointments",
                    method: "DELETE",
                    queryParams: ["id": String(appt.id)]
                )
                await fetchCalendarData()
                await MainActor.run {
                    toast = ToastMessage(message: "已成功刪除預約單")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: "刪除失敗: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }
    
    private func deleteHoliday(_ holiday: Holiday) {
        Task {
            do {
                let _: APIStandardResponse<[String: String]>? = try await APIService.shared.request(
                    path: "/api/holidays",
                    method: "DELETE",
                    queryParams: ["id": String(holiday.id)]
                )
                await fetchCalendarData()
                await MainActor.run {
                    toast = ToastMessage(message: "已刪除公休設定")
                }
            } catch {
                await MainActor.run {
                    toast = ToastMessage(message: error.localizedDescription, isError: true)
                }
            }
        }
    }
}
